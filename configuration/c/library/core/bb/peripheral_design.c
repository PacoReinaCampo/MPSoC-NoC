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

#include "peripheral_design.h"

#include <stdlib.h>
#include <string.h>

enum { MAX_NOC_SNAPSHOTS = 256 };
typedef struct {

    bool snapshot, staged;
    uint32_t snapshot_addr, staged_addr;
    uint16_t high, low;
    uint16_t rx_high[MAX_NOC_SNAPSHOTS];
} bus_state;

enum { LOCAL, EAST, WEST, NORTH, SOUTH, PORT_COUNT, MAX_TILES = 256 };
typedef struct {
    bool valid;
    unsigned source, destination;
    uint32_t data;
} packet;

typedef struct {
    packet slots[PORT_COUNT];
    uint32_t tx_data, rx_data;
    unsigned tx_dest, rx_source, grant;
    bool irq_enable, received;
} tile_state;

typedef struct {
    tile_state tiles[MAX_TILES];
    unsigned count;
} core_state;

struct peripheral_design {
    peripheral_config config;
    core_state core;
    bus_state *ports;
    uint64_t cycle;
    uint64_t window;
};

/* Expand four byte enables to the corresponding little-endian data lanes. */
static uint32_t byte_mask(unsigned strobe)
{
    uint32_t mask = 0;
    for (unsigned lane = 0; lane < 4; ++lane) {
        if (strobe & (1u << lane))
            mask |= UINT32_C(0xff) << (8 * lane);
    }
    return mask;
}

/* Convert a naturally aligned size code into a nonzero byte-lane mask. */
static unsigned lanes(uint64_t address, unsigned size)
{
    if (size > 2 || address > UINT32_MAX)
        return 0;
    unsigned bytes = 1u << size;
    if (address & (bytes - 1))
        return 0;
    return ((1u << bytes) - 1) << (address & 3);
}

static bool in_window(const peripheral_design *m, uint32_t address);
static peripheral_status drive_transfer(peripheral_design *m, bool write, uint32_t address,
                                        unsigned size, unsigned mask, uint32_t *value);
static peripheral_status read_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                   bool commit, uint32_t *value);
static peripheral_status write_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                    uint32_t data);
static peripheral_status access_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                     uint32_t data, bool commit);

static bool core_init(peripheral_design *m)
{
    if (!m->config.mesh_x || m->config.mesh_x > 16 || !m->config.mesh_y || m->config.mesh_y > 16)
        return false;
    m->core.count = m->config.mesh_x * m->config.mesh_y;
    m->window = m->core.count * NOC_TILE_STRIDE;
    return true;
}

static void core_destroy(peripheral_design *m)
{
    (void)m;
}

static void core_reset(peripheral_design *m)
{
    memset(m->core.tiles, 0, m->core.count * sizeof(*m->core.tiles));
}

static peripheral_status core_read(peripheral_design *m, uint32_t offset, unsigned strobe,
                                   bool commit, uint32_t *value)
{
    unsigned node = offset / NOC_TILE_STRIDE;
    tile_state *t = &m->core.tiles[node];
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

static peripheral_status core_write(peripheral_design *m, uint32_t offset, unsigned strobe,
                                    uint32_t data, bool commit)
{
    if (!strobe)
        return PERIPHERAL_OK;
    const unsigned node = offset / NOC_TILE_STRIDE;
    tile_state *t = &m->core.tiles[node];
    uint32_t old = 0;
    core_read(m, offset, 15, false, &old);
    const uint32_t mask = byte_mask(strobe);
    const uint32_t value = (old & ~mask) | (data & mask);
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
            packet local = {true, node, t->tx_dest, t->tx_data};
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

static void core_before(peripheral_design *m, const peripheral_input *i, peripheral_output *o)
{
    (void)i;
    for (unsigned node = 0; node < m->core.count; ++node) {
        const tile_state *t = &m->core.tiles[node];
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

/* Use one post-MMIO snapshot so a flit moves at most one hop per edge. */
static void core_after(peripheral_design *m, const peripheral_input *i, const peripheral_output *o)
{
    (void)i;
    (void)o;
    tile_state snapshot[MAX_TILES];
    const unsigned count = m->core.count;
    memcpy(snapshot, m->core.tiles, count * sizeof(*snapshot));
    for (unsigned node = 0; node < count; ++node) {
        tile_state *t = &m->core.tiles[node];
        for (unsigned offset = 0; offset < PORT_COUNT; ++offset) {
            unsigned port = (snapshot[node].grant + offset) % PORT_COUNT;
            packet p = snapshot[node].slots[port];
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

/* Preserve a high-half snapshot across the two beats of a word read. */
static void bus_tick(peripheral_design *m, bus_state *s, const peripheral_input *i,
                     peripheral_output *o)
{
    if (i->reset || !i->per_en)
        return;
    if (i->per_addr >= 16384 || i->per_we > 3 || i->per_din > UINT16_MAX) {
        o->per_error = true;
        return;
    }
    uint32_t address = i->per_addr << 1;
    const uint32_t word = address & ~UINT32_C(3);
    const unsigned half = address & 2;
    const unsigned shift = 8 * half;
    uint32_t data = 0;
    peripheral_status status = PERIPHERAL_OK;
    /* Keep an independent popped mailbox snapshot for each tile. */
    if (in_window(m, address)) {
        const unsigned offset = word - m->config.base_addr;
        if (offset % NOC_TILE_STRIDE == NOC_RX_DATA && !i->per_we) {
            const unsigned tile = offset / NOC_TILE_STRIDE;
            if (half) {
                o->per_dout = s->rx_high[tile];
            } else {
                read_word(m, word, 15, true, &data);
                s->rx_high[tile] = (uint16_t)(data >> 16);
                o->per_dout = (uint16_t)data;
            }
            return;
        }
    }
    if (i->per_we) {
        s->snapshot = false;
        status = write_word(m, address, i->per_we << half, i->per_din << shift);
    } else if (half && s->snapshot && s->snapshot_addr == word) {
        o->per_dout = s->high;
        s->snapshot = false;
    } else {
        status = read_word(m, word, 15, !half, &data);
        o->per_dout = (uint16_t)(data >> shift);
        s->snapshot = !half && status == PERIPHERAL_OK;
        s->snapshot_addr = word;
        s->high = (uint16_t)(data >> 16);
    }
    o->per_error = status != PERIPHERAL_OK;
}

peripheral_config peripheral_defaults(void)
{
    peripheral_config options = {0};
    options.base_addr = 0x180;
    options.id_width = 4;
    options.timeout = 32;
    options.mesh_x = 2;
    options.mesh_y = 2;
    return options;
}

peripheral_design *peripheral_create(const peripheral_config *config)
{
    peripheral_design *m = (peripheral_design *)calloc(1, sizeof(*m));
    if (!m)
        return NULL;
    m->config = config ? *config : peripheral_defaults();
    if (m->config.base_addr % 4 || m->config.id_width < 1 || m->config.id_width > 16 ||
        !m->config.timeout || !core_init(m) ||
        (uint64_t)m->config.base_addr + m->window > UINT64_C(0x8000) ||
        1 > SIZE_MAX / sizeof(*m->ports)) {
        peripheral_destroy(m);
        return NULL;
    }
    m->ports = (bus_state *)calloc(1, sizeof(*m->ports));
    if (!m->ports) {
        peripheral_destroy(m);
        return NULL;
    }
    core_reset(m);
    return m;
}

void peripheral_destroy(peripheral_design *m)
{
    if (m) {
        core_destroy(m);
        free(m->ports);
        free(m);
    }
}

/* Keep unmapped addresses distinct from access errors for protocols with both codes. */
static bool in_window(const peripheral_design *m, uint32_t address)
{
    return address >= m->config.base_addr && address - m->config.base_addr < m->window;
}

static peripheral_status read_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                   bool commit, uint32_t *value)
{
    *value = 0;
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    peripheral_status status = core_read(m, offset, strobe, commit, value);
    *value &= byte_mask(strobe);
    return status;
}

static peripheral_status access_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                     uint32_t data, bool commit)
{
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    return core_write(m, offset, strobe, data, commit);
}

static peripheral_status write_word(peripheral_design *m, uint32_t address, unsigned strobe,
                                    uint32_t data)
{
    return access_word(m, address, strobe, data, true);
}

peripheral_status peripheral_peek(peripheral_design *m, uint32_t address, uint32_t *value)
{
    if (!m || !value)
        return PERIPHERAL_ACCESS_ERROR;
    return read_word(m, address, 15, false, value);
}

uint64_t peripheral_cycle(const peripheral_design *m)
{
    return m->cycle;
}

peripheral_output peripheral_tick(peripheral_design *m, peripheral_input i)
{
    const bool reset = i.reset;
    bus_state *s = m->ports;
    if (reset) {
        memset(s, 0, 1 * sizeof(*s));
        core_reset(m);
    }
    peripheral_output o = {0};
    core_before(m, &i, &o);
    bus_tick(m, s, &i, &o);
    if (!reset)
        core_after(m, &i, &o);
    ++m->cycle;
    return o;
}

peripheral_status peripheral_transfer(peripheral_design *m, bool write, uint32_t offset,
                                      unsigned bytes, uint32_t *value)
{
    if (!m || !value || (bytes != 1 && bytes != 2 && bytes != 4))
        return PERIPHERAL_ACCESS_ERROR;
    uint64_t address = (uint64_t)m->config.base_addr + offset;
    unsigned size = bytes == 4 ? 2 : bytes - 1;
    unsigned mask = lanes(address, size);
    if (!mask || (write && bytes < 4 && *value > ((1u << (8 * bytes)) - 1)))
        return PERIPHERAL_ACCESS_ERROR;

    const unsigned shift = 8 * (address & 3);
    uint32_t data = write ? *value << shift : 0;
    peripheral_status status = drive_transfer(m, write, (uint32_t)address, size, mask, &data);
    if (status == PERIPHERAL_OK && !write)
        *value = (data & byte_mask(mask)) >> shift;
    return status;
}

static peripheral_status drive_transfer(peripheral_design *m, bool write, uint32_t address,
                                        unsigned size, unsigned mask, uint32_t *value)
{
    peripheral_input i = {0};

    const uint32_t word = address & ~UINT32_C(3);
    unsigned start = size == 2 ? 0 : (address & 2) / 2;
    unsigned end = size == 2 ? 2 : start + 1;
    uint32_t result = 0;
    i.per_en = true;
    for (unsigned half = start; half < end; ++half) {
        i.per_addr = (word >> 1) + half;
        i.per_we = write ? (mask >> (2 * half)) & 3 : 0;
        i.per_din = (*value >> (16 * half)) & 65535;
        peripheral_output o = peripheral_tick(m, i);
        if (o.per_error)
            return PERIPHERAL_ACCESS_ERROR;
        result |= (uint32_t)o.per_dout << (16 * half);
    }
    if (!write)
        *value = result;
    return PERIPHERAL_OK;
}
