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

struct axi_burst {
    bool active, valid;
    uint32_t address;
    unsigned count, index, size, type, id;
    peripheral_status error;
};
typedef struct {
    struct axi_burst aw, ar;
    bool wbuf, last, bvalid, rvalid, rlast;
    unsigned strobe, bid, rid;
    peripheral_status bresp, rresp;
    uint32_t wdata, rdata;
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

/* Compute each address from the burst descriptor instead of buffering every beat. */
static uint64_t beat_address(const struct axi_burst *b, unsigned index)
{
    const uint64_t stride = UINT64_C(1) << b->size;
    const uint64_t next = (uint64_t)b->address + index * stride;
    if (b->type == 0)
        return b->address;
    if (b->type == 2) {
        const uint64_t span = b->count * stride;
        const uint64_t base = (uint64_t)b->address / span * span;
        return base + (next - base) % span;
    }
    return next;
}

static void start_burst(struct axi_burst *b, uint32_t address, unsigned length, unsigned size,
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
        const uint64_t a = beat_address(b, beat);
        if (a / 4096 != address / 4096 || (a + (1u << size) - 1) / 4096 != address / 4096)
            return;
    }
    b->error = PERIPHERAL_OK;
    b->valid = true;
}

/* A one-beat elastic W buffer allows write data to arrive before its address. */
static void bus_tick(peripheral_design *m, bus_state *s, const peripheral_input *i,
                     peripheral_output *o)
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
        struct axi_burst *b = &s->aw;
        const bool final = b->index + 1 == b->count;
        peripheral_status status = PERIPHERAL_OK;
        /* Keep processing valid beats after a prior per-beat error. */
        if (final != s->last) {
            status = PERIPHERAL_ACCESS_ERROR;
        } else if (b->valid) {
            const uint32_t address = (uint32_t)beat_address(b, b->index);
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
        struct axi_burst *b = &s->ar;
        s->rdata = 0;
        s->rresp = b->error;
        if (b->error == PERIPHERAL_OK) {
            const uint32_t address = (uint32_t)beat_address(b, b->index);
            s->rresp = read_word(m, address, lanes(address, b->size), true, &s->rdata);
        }
        s->rvalid = true;
        s->rlast = ++b->index == b->count;
        s->rid = b->id;
    }
}

peripheral_config peripheral_defaults(void)
{
    peripheral_config options = {0};
    options.base_addr = 0;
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
        (uint64_t)m->config.base_addr + m->window > UINT64_C(0x100000000) ||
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
        peripheral_output o = peripheral_tick(m, i);
        if (accepted && write && o.bvalid)
            return (peripheral_status)o.bresp;
        if (accepted && !write && o.rvalid) {
            *value = o.rdata;
            return (peripheral_status)o.rresp;
        }
        i.awvalid = i.awvalid && !o.awready;
        i.wvalid = i.wvalid && !o.wready;
        i.arvalid = i.arvalid && !o.arready;
        accepted = !i.awvalid && !i.wvalid && !i.arvalid;
    }
    return PERIPHERAL_TIMEOUT;
}
