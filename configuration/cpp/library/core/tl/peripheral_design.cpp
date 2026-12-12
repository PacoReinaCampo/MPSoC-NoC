// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////


#include "peripheral_design.hpp"

#include <algorithm>
#include <stdexcept>
#include <vector>

namespace mpsoc
{
namespace noc
{
namespace tl
{

namespace detail
{
struct BusState {

    bool valid, denied, get;
    std::uint32_t data;
    unsigned size, source;
};

enum { LOCAL, EAST, WEST, NORTH, SOUTH, PORT_COUNT, MAX_TILES = 256 };
struct Packet {
    bool valid;
    unsigned source, destination;
    std::uint32_t data;
};

struct TileState {
    Packet slots[PORT_COUNT];
    std::uint32_t tx_data, rx_data;
    unsigned tx_dest, rx_source, grant;
    bool irq_enable, received;
};

struct CoreState {
    TileState tiles[MAX_TILES];
    unsigned count;
};

struct ModelState {
    Config config;
    CoreState core;
    std::vector<BusState> ports;
    std::uint64_t cycle;
    std::uint64_t window;
};

/* Expand four byte enables to the corresponding little-endian data lanes. */
static std::uint32_t byte_mask(unsigned strobe)
{
    std::uint32_t mask = 0;
    for (unsigned lane = 0; lane < 4; ++lane) {
        if (strobe & (1u << lane))
            mask |= UINT32_C(0xff) << (8 * lane);
    }
    return mask;
}

/* Convert a naturally aligned size code into a nonzero byte-lane mask. */
static unsigned lanes(std::uint64_t address, unsigned size)
{
    if (size > 2 || address > UINT32_MAX)
        return 0;
    unsigned bytes = 1u << size;
    if (address & (bytes - 1))
        return 0;
    return ((1u << bytes) - 1) << (address & 3);
}

static bool in_window(const ModelState *m, std::uint32_t address);
static Status drive_transfer(ModelState *m, bool write, std::uint32_t address, unsigned size,
                             unsigned mask, std::uint32_t *value);
static Status read_word(ModelState *m, std::uint32_t address, unsigned strobe, bool commit,
                        std::uint32_t *value);
static Status write_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data);
static Status access_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data,
                          bool commit);

static bool core_init(ModelState *m)
{
    if (!m->config.mesh_x || m->config.mesh_x > 16 || !m->config.mesh_y || m->config.mesh_y > 16)
        return false;
    m->core.count = m->config.mesh_x * m->config.mesh_y;
    m->window = m->core.count * NOC_TILE_STRIDE;
    return true;
}

static void core_reset(ModelState *m)
{
    std::fill_n(m->core.tiles, m->core.count, TileState{});
}

static Status core_read(ModelState *m, std::uint32_t offset, unsigned strobe, bool commit,
                        std::uint32_t *value)
{
    unsigned node = offset / NOC_TILE_STRIDE;
    TileState *t = &m->core.tiles[node];
    switch (offset % NOC_TILE_STRIDE) {
    case NOC_TX_DATA:
        *value = t->tx_data;
        break;
    case NOC_TX_DEST:
        *value = t->tx_dest;
        break;
    case NOC_COMMAND:
        *value = 0;
        break;
    case NOC_RX_DATA:
        *value = t->received ? t->rx_data : 0;
        if (commit && strobe)
            t->received = false;
        break;
    case NOC_RX_SOURCE:
        *value = t->rx_source;
        break;
    case NOC_STATUS:
        *value = (!t->slots[LOCAL].valid) | (t->received << 1);
        break;
    case NOC_IRQ_ENABLE:
        *value = t->irq_enable;
        break;
    case NOC_NODE_INFO:
        *value = node | (m->config.mesh_x << 8) | (m->config.mesh_y << 16);
        break;
    }
    return PERIPHERAL_OK;
}

static Status core_write(ModelState *m, std::uint32_t offset, unsigned strobe, std::uint32_t data,
                         bool commit)
{
    if (!strobe)
        return PERIPHERAL_OK;
    const unsigned node = offset / NOC_TILE_STRIDE;
    TileState *t = &m->core.tiles[node];
    std::uint32_t old = 0;
    core_read(m, offset, 15, false, &old);
    const std::uint32_t mask = byte_mask(strobe);
    const std::uint32_t value = (old & ~mask) | (data & mask);
    switch (offset % NOC_TILE_STRIDE) {
    case NOC_TX_DATA:
        if (commit)
            t->tx_data = value;
        break;
    case NOC_TX_DEST:
        if (value >= m->core.count)
            return PERIPHERAL_ACCESS_ERROR;
        if (commit)
            t->tx_dest = value;
        break;
    case NOC_COMMAND:
        if (value & 1) {
            if (t->slots[LOCAL].valid)
                return PERIPHERAL_ACCESS_ERROR;
            Packet local = {true, node, t->tx_dest, t->tx_data};
            if (commit)
                t->slots[LOCAL] = local;
        }
        break;
    case NOC_IRQ_ENABLE:
        if (commit)
            t->irq_enable = (value & 1) != 0;
        break;
    default:
        return PERIPHERAL_ACCESS_ERROR;
    }
    return PERIPHERAL_OK;
}

static void core_before(ModelState *m, const Input *i, Output *o)
{
    (void)i;
    for (unsigned node = 0; node < m->core.count; ++node) {
        const TileState *t = &m->core.tiles[node];
        o->irq |= t->irq_enable && t->received;
    }
}

/* Route along X before Y. Return the neighbor and its directional input slot. */
static unsigned route(unsigned width, unsigned node, unsigned dest, unsigned *direction)
{
    unsigned x = node % width;
    unsigned dest_x = dest % width;
    if (dest_x > x) {
        *direction = EAST;
        return node + 1;
    }
    if (dest_x < x) {
        *direction = WEST;
        return node - 1;
    }
    if (dest > node) {
        *direction = NORTH;
        return node + width;
    }
    if (dest < node) {
        *direction = SOUTH;
        return node - width;
    }
    *direction = LOCAL;
    return node;
}

/* Use one post-MMIO snapshot so a Flit moves at most one hop per edge. */
static void core_after(ModelState *m, const Input *i, const Output *o)
{
    (void)i;
    (void)o;
    TileState snapshot[MAX_TILES];
    const unsigned count = m->core.count;
    std::copy_n(m->core.tiles, count, snapshot);
    for (unsigned node = 0; node < count; ++node) {
        TileState *t = &m->core.tiles[node];
        for (unsigned offset = 0; offset < PORT_COUNT; ++offset) {
            unsigned port = (snapshot[node].grant + offset) % PORT_COUNT;
            Packet p = snapshot[node].slots[port];
            if (!p.valid)
                continue;
            unsigned direction;
            unsigned neighbor = route(m->config.mesh_x, node, p.destination, &direction);
            if (direction == LOCAL) {
                if (snapshot[node].received)
                    continue;
                t->received = true;
                t->rx_data = p.data;
                t->rx_source = p.source;
            } else {
                if (snapshot[neighbor].slots[direction].valid)
                    continue;
                m->core.tiles[neighbor].slots[direction] = p;
            }
            t->slots[port].valid = false;
            t->grant = (port + 1) % PORT_COUNT;
            break;
        }
    }
}

/* Keep the D response stable until the initiator accepts it. */
static void bus_tick(ModelState *m, BusState *s, const Input *i, Output *o)
{
    if (i->reset)
        return;
    o->a_ready = !s->valid;
    if (s->valid) {
        o->d_valid = true;
        o->d_opcode = s->get ? 1 : 0;
        o->d_size = s->size;
        o->d_source = s->source;
        o->d_denied = s->denied;
        o->d_corrupt = s->denied && s->get;
        o->d_data = s->data;
        if (i->d_ready)
            s->valid = false;
    }
    if (i->a_valid && o->a_ready) {
        const unsigned select = lanes(i->a_address, i->a_size);
        const bool get = i->a_opcode == 4;
        const bool full = i->a_opcode == 0;
        const bool partial = i->a_opcode == 1;
        Status status = PERIPHERAL_ACCESS_ERROR;
        s->data = 0;
        if (select && !i->a_param && !i->a_corrupt && i->a_mask <= 15 &&
            i->a_source < (1u << m->config.id_width) &&
            (((get || full) && i->a_mask == select) || (partial && !(i->a_mask & ~select)))) {
            if (get)
                status = read_word(m, i->a_address, select, true, &s->data);
            else
                status = write_word(m, i->a_address, i->a_mask, i->a_data);
        }
        s->valid = true;
        s->denied = status != PERIPHERAL_OK;
        s->get = get;
        s->size = i->a_size;
        s->source = i->a_source;
    }
}

/* Keep unmapped addresses distinct from access errors for protocols with both codes. */
static bool in_window(const ModelState *m, std::uint32_t address)
{
    return address >= m->config.base_addr && address - m->config.base_addr < m->window;
}

static Status read_word(ModelState *m, std::uint32_t address, unsigned strobe, bool commit,
                        std::uint32_t *value)
{
    *value = 0;
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const std::uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    Status status = core_read(m, offset, strobe, commit, value);
    *value &= byte_mask(strobe);
    return status;
}

static Status access_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data,
                          bool commit)
{
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const std::uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    return core_write(m, offset, strobe, data, commit);
}

static Status write_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data)
{
    return access_word(m, address, strobe, data, true);
}

static Output tick(ModelState *m, const Input &i)
{
    const bool reset = i.reset;
    auto *s = &m->ports.front();
    if (reset) {
        std::fill(m->ports.begin(), m->ports.end(), BusState{});
        core_reset(m);
    }
    Output o{};
    core_before(m, &i, &o);
    bus_tick(m, s, &i, &o);
    if (!reset)
        core_after(m, &i, &o);
    ++m->cycle;
    return o;
}

static Status transfer(ModelState *m, bool write, std::uint32_t offset, unsigned bytes,
                       std::uint32_t *value)
{
    if (bytes != 1 && bytes != 2 && bytes != 4)
        return PERIPHERAL_ACCESS_ERROR;
    std::uint64_t address = static_cast<std::uint64_t>(m->config.base_addr) + offset;
    unsigned size = bytes == 4 ? 2 : bytes - 1;
    unsigned mask = lanes(address, size);
    if (!mask || (write && bytes < 4 && *value > ((1u << (8 * bytes)) - 1)))
        return PERIPHERAL_ACCESS_ERROR;

    const unsigned shift = 8 * (address & 3);
    std::uint32_t data = write ? *value << shift : 0;
    Status status =
        drive_transfer(m, write, static_cast<std::uint32_t>(address), size, mask, &data);
    if (status == PERIPHERAL_OK && !write)
        *value = (data & byte_mask(mask)) >> shift;
    return status;
}

static Status drive_transfer(ModelState *m, bool write, std::uint32_t address, unsigned size,
                             unsigned mask, std::uint32_t *value)
{
    Input i{};

    i.a_valid = true;
    i.a_address = address;
    i.a_opcode = write ? 0 : 4;
    i.a_size = size;
    i.a_mask = mask;
    i.a_data = *value;
    i.d_ready = true;
    bool accepted = false;
    for (unsigned cycle = 0; cycle < m->config.timeout; ++cycle) {
        Output o = tick(m, i);
        if (accepted && o.d_valid) {
            if (!write)
                *value = o.d_data;
            return o.d_denied ? PERIPHERAL_ACCESS_ERROR : PERIPHERAL_OK;
        }
        if (o.a_ready) {
            accepted = true;
            i.a_valid = false;
        }
    }
    return PERIPHERAL_TIMEOUT;
}

} // namespace detail

Config PeripheralDesign::defaults() noexcept
{
    Config options{};
    options.base_addr = 0;
    options.id_width = 4;
    options.timeout = 32;
    options.mesh_x = 2;
    options.mesh_y = 2;
    return options;
}

PeripheralDesign::PeripheralDesign(const Config &config) : state_(new detail::ModelState{})
{
    auto *m = state_.get();
    m->config = config;
    if (m->config.base_addr % 4 || m->config.id_width < 1 || m->config.id_width > 16 ||
        !m->config.timeout || !detail::core_init(m) ||
        static_cast<std::uint64_t>(m->config.base_addr) + m->window > UINT64_C(0x100000000))
        throw std::invalid_argument("Invalid peripheral configuration");

    m->ports.resize(1);
    detail::core_reset(m);
}

PeripheralDesign::~PeripheralDesign() = default;

Output PeripheralDesign::tick(const Input &input)
{
    return detail::tick(state_.get(), input);
}

Status PeripheralDesign::transfer(bool write, std::uint32_t offset, unsigned bytes,
                                  std::uint32_t &value)
{
    return detail::transfer(state_.get(), write, offset, bytes, &value);
}

Status PeripheralDesign::peek(std::uint32_t address, std::uint32_t &value) const
{
    return detail::read_word(state_.get(), address, 15, false, &value);
}

std::uint64_t PeripheralDesign::cycle() const noexcept
{
    return state_->cycle;
}

} // namespace tl
} // namespace noc
} // namespace mpsoc
