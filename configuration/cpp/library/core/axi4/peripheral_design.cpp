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
namespace axi4
{

namespace detail
{
struct AxiBurst {
    bool active, valid;
    std::uint32_t address;
    unsigned count, index, size, type, id;
    Status error;
};
struct BusState {
    struct AxiBurst aw, ar;
    bool wbuf, last, bvalid, rvalid, rlast;
    unsigned strobe, bid, rid;
    Status bresp, rresp;
    std::uint32_t wdata, rdata;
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

/* Compute each address from the burst descriptor instead of buffering every beat. */
static std::uint64_t beat_address(const AxiBurst *b, unsigned index)
{
    const std::uint64_t stride = UINT64_C(1) << b->size;
    const std::uint64_t next = static_cast<std::uint64_t>(b->address) + index * stride;
    if (b->type == 0)
        return b->address;
    if (b->type == 2) {
        const std::uint64_t span = b->count * stride;
        const std::uint64_t base = static_cast<std::uint64_t>(b->address) / span * span;
        return base + (next - base) % span;
    }
    return next;
}

static void start_burst(AxiBurst *b, std::uint32_t address, unsigned length, unsigned size,
                        unsigned type, unsigned id, bool lock, unsigned width)
{
    b->active = true;
    b->valid = false;
    b->address = address;
    b->count = length < 256 ? length + 1 : 256;
    b->index = 0;
    b->size = size;
    b->type = type;
    b->id = id;
    b->error = PERIPHERAL_ACCESS_ERROR;
    if (!lanes(address, size) || length > 255 || type > 2 || lock || id >= (1u << width) ||
        (type == 0 && b->count > 16) ||
        (type == 2 && b->count != 2 && b->count != 4 && b->count != 8 && b->count != 16))
        return;
    for (unsigned beat = 0; beat < b->count; ++beat) {
        const std::uint64_t a = beat_address(b, beat);
        if (a / 4096 != address / 4096 || (a + (1u << size) - 1) / 4096 != address / 4096)
            return;
    }
    b->error = PERIPHERAL_OK;
    b->valid = true;
}

/* A one-beat elastic W buffer allows write data to arrive before its address. */
static void bus_tick(ModelState *m, BusState *s, const Input *i, Output *o)
{
    if (i->reset)
        return;
    o->awready = !s->aw.active && !s->bvalid;
    o->wready = !s->wbuf && !s->bvalid;
    o->arready = !s->ar.active && !s->rvalid;
    o->bvalid = s->bvalid;
    o->rvalid = s->rvalid;
    if (s->bvalid) {
        o->bid = s->bid;
        o->bresp = s->bresp;
        if (i->bready)
            s->bvalid = false;
    }
    if (s->rvalid) {
        o->rid = s->rid;
        o->rdata = s->rdata;
        o->rresp = s->rresp;
        o->rlast = s->rlast;
        if (i->rready) {
            if (s->rlast)
                s->ar.active = false;
            s->rvalid = false;
        }
    }
    if (i->awvalid && o->awready)
        start_burst(&s->aw, i->awaddr, i->awlen, i->awsize, i->awburst, i->awid, i->awlock,
                    m->config.id_width);
    if (i->arvalid && o->arready)
        start_burst(&s->ar, i->araddr, i->arlen, i->arsize, i->arburst, i->arid, i->arlock,
                    m->config.id_width);
    if (i->wvalid && o->wready) {
        s->wbuf = true;
        s->wdata = i->wdata;
        s->strobe = i->wstrb;
        s->last = i->wlast;
    }
    if (s->aw.active && s->wbuf) {
        AxiBurst *b = &s->aw;
        const bool final = b->index + 1 == b->count;
        Status status = PERIPHERAL_OK;
        /* Keep processing valid beats after a prior per-beat error. */
        if (final != s->last) {
            status = PERIPHERAL_ACCESS_ERROR;
        } else if (b->valid) {
            const std::uint32_t address = static_cast<std::uint32_t>(beat_address(b, b->index));
            const unsigned select = lanes(address, b->size);
            status = (s->strobe & ~select) ? PERIPHERAL_ACCESS_ERROR
                                           : write_word(m, address, s->strobe, s->wdata);
        }
        if (status > b->error)
            b->error = status;
        ++b->index;
        s->wbuf = false;
        if (final || s->last) {
            b->active = false;
            s->bvalid = true;
            s->bid = b->id;
            s->bresp = b->error;
        }
    } else if (s->ar.active && !s->rvalid) {
        AxiBurst *b = &s->ar;
        s->rdata = 0;
        s->rresp = b->error;
        if (b->error == PERIPHERAL_OK) {
            const std::uint32_t address = static_cast<std::uint32_t>(beat_address(b, b->index));
            s->rresp = read_word(m, address, lanes(address, b->size), true, &s->rdata);
        }
        s->rvalid = true;
        s->rlast = ++b->index == b->count;
        s->rid = b->id;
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

    i.awvalid = i.wvalid = write;
    i.arvalid = !write;
    i.awaddr = i.araddr = address;
    i.awsize = i.arsize = size;
    i.awburst = i.arburst = 1;
    i.wlast = true;
    i.wstrb = mask;
    i.wdata = *value;
    i.bready = i.rready = true;
    bool accepted = false;
    for (unsigned cycle = 0; cycle < m->config.timeout; ++cycle) {
        Output o = tick(m, i);
        if (accepted && write && o.bvalid)
            return static_cast<Status>(o.bresp);
        if (accepted && !write && o.rvalid) {
            *value = o.rdata;
            return static_cast<Status>(o.rresp);
        }
        i.awvalid = i.awvalid && !o.awready;
        i.wvalid = i.wvalid && !o.wready;
        i.arvalid = i.arvalid && !o.arready;
        accepted = !i.awvalid && !i.wvalid && !i.arvalid;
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

} // namespace axi4
} // namespace noc
} // namespace mpsoc
