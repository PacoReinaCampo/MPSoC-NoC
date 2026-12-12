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

// Status is the result of an MMIO or blocking bus transaction.
pub type Status = u32;

pub const STATUS_OK: Status = 0;
pub const STATUS_ACCESS_ERROR: Status = 2;
pub const STATUS_DECODE_ERROR: Status = 3;
pub const STATUS_TIMEOUT: Status = 4;

// Config controls the address window, bus timing, and peripheral capacity.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Config {
    pub base_addr: u32,
    pub wait_states: u32,
    pub id_width: u32,
    pub timeout: u32,
    pub word_addressed: bool,
    pub mesh_x: u32,
    pub mesh_y: u32,
}

pub const NOC_TILE_STRIDE: u32 = 32;
pub const NOC_TX_DATA: u32 = 0;
pub const NOC_TX_DEST: u32 = 4;
pub const NOC_COMMAND: u32 = 8;
pub const NOC_RX_DATA: u32 = 12;
pub const NOC_RX_SOURCE: u32 = 16;
pub const NOC_STATUS: u32 = 20;
pub const NOC_IRQ_ENABLE: u32 = 24;
pub const NOC_NODE_INFO: u32 = 28;

// Input models aXI4 accepts independent AW, W and AR handshakes and retains stalled responses.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Input {
    pub reset: bool,
    pub aw_valid: bool,
    pub aw_lock: bool,
    pub w_valid: bool,
    pub w_last: bool,
    pub b_ready: bool,
    pub ar_valid: bool,
    pub ar_lock: bool,
    pub r_ready: bool,
    pub aw_addr: u32,
    pub ar_addr: u32,
    pub w_data: u32,
    pub awid: u32,
    pub aw_len: u32,
    pub aw_size: u32,
    pub aw_burst: u32,
    pub w_strb: u32,
    pub arid: u32,
    pub ar_len: u32,
    pub ar_size: u32,
    pub ar_burst: u32,
    pub aw_cache: u32,
    pub aw_prot: u32,
    pub aw_qos: u32,
    pub aw_region: u32,
    pub ar_cache: u32,
    pub ar_prot: u32,
    pub ar_qos: u32,
    pub ar_region: u32,
}

// Output contains the observed signals for a bus cycle.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Output {
    pub aw_ready: bool,
    pub w_ready: bool,
    pub b_valid: bool,
    pub ar_ready: bool,
    pub r_valid: bool,
    pub r_last: bool,
    pub r_data: u32,
    pub bid: u32,
    pub b_resp: u32,
    pub rid: u32,
    pub r_resp: u32,
    pub irq: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct AxiBurst {
    active: bool,
    valid: bool,
    address: u32,
    count: u32,
    index: u32,
    size: u32,
    kind: u32,
    id: u32,
    error: Status,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    aw: AxiBurst,
    ar: AxiBurst,
    wbuf: bool,
    last: bool,
    bvalid: bool,
    rvalid: bool,
    rlast: bool,
    strobe: u32,
    bid: u32,
    rid: u32,
    bresp: Status,
    rresp: Status,
    wdata: u32,
    rdata: u32,
}

pub const LOCAL: u32 = 0;
pub const EAST: u32 = 1;
pub const WEST: u32 = 2;
pub const NORTH: u32 = 3;
pub const SOUTH: u32 = 4;
const PORT_COUNT: u32 = 5;
const MAX_TILES: usize = 256;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct Packet {
    valid: bool,
    source: u32,
    destination: u32,
    data: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct TileState {
    slots: [Packet; 5],
    tx_data: u32,
    rx_data: u32,
    tx_dest: u32,
    rx_source: u32,
    grant: u32,
    irq_enable: bool,
    received: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct CoreState {
    tiles: [TileState; MAX_TILES],
    count: u32,
}

impl Default for CoreState {
    fn default() -> Self {
        Self {
            tiles: [TileState::default(); MAX_TILES],
            count: 0,
        }
    }
}

// Model holds the peripheral and bus state.
#[derive(Debug)]
pub struct Model {
    config: Config,
    core: CoreState,
    ports: Vec<BusState>,
    cycle: u64,
    window: u64,
}

// Expand four byte enables to the corresponding little-endian data lanes.
fn byte_mask(strobe: u32) -> u32 {
    let mut mask: u32 = 0;
    for lane in 0..4 {
        if strobe & 1 << lane != 0 {
            mask |= 0xff << 8 * lane;
        }
    }
    mask
}

// Convert a naturally aligned size code into a nonzero byte-lane mask.
fn lanes(address: u64, size: u32) -> u32 {
    if size > 2 || address > 0xffffffff {
        return 0;
    }
    let bytes: u32 = 1 << size;
    if address & (bytes - 1) as u64 != 0 {
        return 0;
    }
    (1 << bytes) - 1 << (address & 3)
}

fn core_reset(m: &mut Model) {
    m.core.tiles = [TileState::default(); MAX_TILES];
}

fn core_read(m: &mut Model, offset: u32, strobe: u32, commit: bool, value: &mut u32) -> Status {
    let node = offset / NOC_TILE_STRIDE;
    let t = &mut m.core.tiles[node as usize];
    match offset % NOC_TILE_STRIDE {
        NOC_TX_DATA => {
            *value = t.tx_data;
        }
        NOC_TX_DEST => {
            *value = t.tx_dest;
        }
        NOC_COMMAND => {
            *value = 0;
        }
        NOC_RX_DATA => {
            if t.received {
                *value = t.rx_data;
            } else {
                *value = 0;
            }
            if commit && strobe != 0 {
                t.received = false;
            }
        }
        NOC_RX_SOURCE => {
            *value = t.rx_source;
        }
        NOC_STATUS => {
            *value = (bit(!t.slots[LOCAL as usize].valid) as isize | (bit(t.received) as isize) << 1) as u32;
        }
        NOC_IRQ_ENABLE => {
            *value = bit(t.irq_enable);
        }
        NOC_NODE_INFO => {
            *value = node | m.config.mesh_x << 8 | m.config.mesh_y << 16;
        }
        _ => {}
    }
    STATUS_OK
}

fn core_write(m: &mut Model, offset: u32, strobe: u32, data: u32, commit: bool) -> Status {
    if strobe == 0 {
        return STATUS_OK;
    }
    let node = offset / NOC_TILE_STRIDE;
    let mut old: u32 = 0;
    core_read(m, offset, 15, false, &mut old);
    let t = &mut m.core.tiles[node as usize];
    let mask = byte_mask(strobe);
    let value = old & !mask | data & mask;
    match offset % NOC_TILE_STRIDE {
        NOC_TX_DATA => {
            if commit {
                t.tx_data = value;
            }
        }
        NOC_TX_DEST => {
            if value >= m.core.count {
                return STATUS_ACCESS_ERROR;
            }
            if commit {
                t.tx_dest = value;
            }
        }
        NOC_COMMAND => {
            if value & 1 != 0 {
                if t.slots[LOCAL as usize].valid {
                    return STATUS_ACCESS_ERROR;
                }
                let local = Packet { valid: true, source: node, destination: t.tx_dest, data: t.tx_data };
                if commit {
                    t.slots[LOCAL as usize] = local;
                }
            }
        }
        NOC_IRQ_ENABLE => {
            if commit {
                t.irq_enable = value & 1 != 0;
            }
        }
        _ => {
            return STATUS_ACCESS_ERROR;
        }
    }
    STATUS_OK
}

fn core_before(m: &mut Model, _i: &Input, o: &mut Output) {
    for node in 0..m.core.count {
        let t = &m.core.tiles[node as usize];
        o.irq = o.irq || t.irq_enable && t.received;
    }
}

// Route along X before Y. Return the neighbor and its directional input slot.
fn route(width: u32, node: u32, dest: u32, direction: &mut u32) -> u32 {
    let x = node % width;
    let dest_x = dest % width;
    if dest_x > x {
        *direction = EAST;
        return node + 1;
    }
    if dest_x < x {
        *direction = WEST;
        return node - 1;
    }
    if dest > node {
        *direction = NORTH;
        return node + width;
    }
    if dest < node {
        *direction = SOUTH;
        return node - width;
    }
    *direction = LOCAL;
    node
}

// Compute each address from the burst descriptor instead of buffering every beat.
fn beat_address(b: &AxiBurst, index: u32) -> u64 {
    let stride: u64 = 0x1 << b.size;
    let next = b.address as u64 + index as u64 * stride;
    if b.kind == 0 {
        return b.address as u64;
    }
    if b.kind == 2 {
        let span = b.count as u64 * stride;
        let base = b.address as u64 / span * span;
        return base + (next - base) % span;
    }
    next
}

fn start_burst(
    b: &mut AxiBurst,
    address: u32,
    length: u32,
    size: u32,
    kind: u32,
    id: u32,
    lock: bool,
    width: u32,
) {
    b.active = true;
    b.valid = false;
    b.address = address;
    if length < 256 {
        b.count = length + 1;
    } else {
        b.count = 256;
    }
    b.index = 0;
    b.size = size;
    b.kind = kind;
    b.id = id;
    b.error = STATUS_ACCESS_ERROR;
    if lanes(address as u64, size) == 0
        || length > 255
        || kind > 2
        || lock
        || id >= 1 << width
        || kind == 0 && b.count > 16
        || kind == 2 && b.count != 2 && b.count != 4 && b.count != 8 && b.count != 16
    {
        return;
    }
    for beat in 0..b.count {
        let a = beat_address(b, beat);
        if a / 4096 != (address / 4096) as u64
            || (a + (1 << size) - 1) / 4096 != (address / 4096) as u64
        {
            return;
        }
    }
    b.error = STATUS_OK;
    b.valid = true;
}

// A one-beat elastic W buffer allows write data to arrive before its address.
fn bus_tick(m: &mut Model, s: &mut BusState, i: &Input, o: &mut Output) {
    if i.reset {
        return;
    }
    o.aw_ready = !s.aw.active && !s.bvalid;
    o.w_ready = !s.wbuf && !s.bvalid;
    o.ar_ready = !s.ar.active && !s.rvalid;
    o.b_valid = s.bvalid;
    o.r_valid = s.rvalid;
    if s.bvalid {
        o.bid = s.bid;
        o.b_resp = s.bresp;
        if i.b_ready {
            s.bvalid = false;
        }
    }
    if s.rvalid {
        o.rid = s.rid;
        o.r_data = s.rdata;
        o.r_resp = s.rresp;
        o.r_last = s.rlast;
        if i.r_ready {
            if s.rlast {
                s.ar.active = false;
            }
            s.rvalid = false;
        }
    }
    if i.aw_valid && o.aw_ready {
        start_burst(&mut s.aw, i.aw_addr, i.aw_len, i.aw_size, i.aw_burst, i.awid, i.aw_lock, m.config.id_width);
    }
    if i.ar_valid && o.ar_ready {
        start_burst(&mut s.ar, i.ar_addr, i.ar_len, i.ar_size, i.ar_burst, i.arid, i.ar_lock, m.config.id_width);
    }
    if i.w_valid && o.w_ready {
        s.wbuf = true;
        s.wdata = i.w_data;
        s.strobe = i.w_strb;
        s.last = i.w_last;
    }
    if s.aw.active && s.wbuf {
        let b = &mut s.aw;
        let last_beat = b.index + 1 == b.count;
        let mut status: Status = STATUS_OK;
        // Keep processing valid beats after a prior per-beat error.
        if last_beat != s.last {
            status = STATUS_ACCESS_ERROR;
        } else if b.valid {
            let address = beat_address(b, b.index) as u32;
            let lane_mask = lanes(address as u64, b.size);
            if s.strobe & !lane_mask != 0 {
                status = STATUS_ACCESS_ERROR;
            } else {
                status = write_word(m, address, s.strobe, s.wdata);
            }
        }
        if status > b.error {
            b.error = status;
        }
        b.index += 1;
        s.wbuf = false;
        if last_beat || s.last {
            b.active = false;
            s.bvalid = true;
            s.bid = b.id;
            s.bresp = b.error;
        }
    } else if s.ar.active && !s.rvalid {
        let b = &mut s.ar;
        s.rdata = 0;
        s.rresp = b.error;
        if b.error == STATUS_OK {
            let address = beat_address(b, b.index) as u32;
            s.rresp = read_word(m, address, lanes(address as u64, b.size), true, &mut s.rdata);
        }
        s.rvalid = true;
        b.index += 1;
        s.rlast = b.index == b.count;
        s.rid = b.id;
    }
}

// Keep unmapped addresses distinct from access errors for protocols with both codes.
fn in_window(m: &Model, address: u32) -> bool {
    address >= m.config.base_addr && ((address - m.config.base_addr) as u64) < m.window
}

fn read_word(m: &mut Model, address: u32, strobe: u32, commit: bool, value: &mut u32) -> Status {
    *value = 0;
    if !in_window(m, address) {
        return STATUS_DECODE_ERROR;
    }
    if strobe > 15 {
        return STATUS_ACCESS_ERROR;
    }
    let offset = address - m.config.base_addr & !0x3;
    let status = core_read(m, offset, strobe, commit, value);
    *value &= byte_mask(strobe);
    status
}

fn access_word(m: &mut Model, address: u32, strobe: u32, data: u32, commit: bool) -> Status {
    if !in_window(m, address) {
        return STATUS_DECODE_ERROR;
    }
    if strobe > 15 {
        return STATUS_ACCESS_ERROR;
    }
    let offset = address - m.config.base_addr & !0x3;
    core_write(m, offset, strobe, data, commit)
}

fn write_word(m: &mut Model, address: u32, strobe: u32, data: u32) -> Status {
    access_word(m, address, strobe, data, true)
}

fn drive_transfer(
    m: &mut Model,
    write: bool,
    address: u32,
    size: u32,
    mask: u32,
    value: &mut u32,
) -> Status {
    let mut i: Input = Input::default();
    i.aw_valid = write;
    i.w_valid = write;
    i.ar_valid = !write;
    i.aw_addr = address;
    i.ar_addr = address;
    i.aw_size = size;
    i.ar_size = size;
    i.aw_burst = 1;
    i.ar_burst = 1;
    i.w_last = true;
    i.w_strb = mask;
    i.w_data = *value;
    i.b_ready = true;
    i.r_ready = true;
    let mut accepted = false;
    for _ in 0..m.config.timeout {
        let o = m.tick(i);
        if accepted && write && o.b_valid {
            return o.b_resp;
        }
        if accepted && !write && o.r_valid {
            *value = o.r_data;
            return o.r_resp;
        }
        i.aw_valid = i.aw_valid && !o.aw_ready;
        i.w_valid = i.w_valid && !o.w_ready;
        i.ar_valid = i.ar_valid && !o.ar_ready;
        accepted = !i.aw_valid && !i.w_valid && !i.ar_valid;
    }
    STATUS_TIMEOUT
}

const ADDRESS_LIMIT: u64 = 4294967296;

// bit encodes a hardware flag in a register or signal word.
fn bit(value: bool) -> u32 {
    if value {
        return 1;
    }
    0
}

// Advance at most one hop per edge using a post-MMIO snapshot of the mesh.
fn core_after(m: &mut Model, _input: &Input, _output: &Output) {
    let snapshot = m.core.tiles;
    for node in 0..m.core.count {
        let idx = node as usize;
        for offset in 0..PORT_COUNT {
            let port = (snapshot[idx].grant + offset) % PORT_COUNT;
            let packet = snapshot[idx].slots[port as usize];
            if !packet.valid {
                continue;
            }
            let mut direction = LOCAL;
            let neighbor = route(m.config.mesh_x, node, packet.destination, &mut direction) as usize;
            if direction == LOCAL {
                if snapshot[idx].received {
                    continue;
                }
                m.core.tiles[idx].received = true;
                m.core.tiles[idx].rx_data = packet.data;
                m.core.tiles[idx].rx_source = packet.source;
            } else {
                if snapshot[neighbor].slots[direction as usize].valid {
                    continue;
                }
                m.core.tiles[neighbor].slots[direction as usize] = packet;
            }
            m.core.tiles[idx].slots[port as usize].valid = false;
            m.core.tiles[idx].grant = (port + 1) % PORT_COUNT;
            break;
        }
    }
}

impl Default for Config {
    fn default() -> Self {
        Self {
            base_addr: 0,
            wait_states: 0,
            id_width: 4,
            timeout: 32,
            word_addressed: false,
            mesh_x: 2,
            mesh_y: 2,
        }
    }
}

impl Model {
    /// Validates the configuration and initializes an independent cycle model.
    pub fn new(c: Config) -> Result<Self, &'static str> {
        if c.base_addr % 4 != 0 || !(1..=16).contains(&c.id_width) || c.timeout == 0 {
            return Err("invalid bus configuration");
        }
        if !(1..=16).contains(&c.mesh_x) || !(1..=16).contains(&c.mesh_y) {
            return Err("invalid mesh dimensions");
        }
        let count = c.mesh_x * c.mesh_y;
        let window = u64::from(count) * u64::from(NOC_TILE_STRIDE);
        if u64::from(c.base_addr) + window > ADDRESS_LIMIT {
            return Err("peripheral window exceeds the bus address space");
        }
        let mut model = Self {
            config: c,
            core: CoreState {
                count,
                ..CoreState::default()
            },
            ports: vec![BusState::default(); 1],
            cycle: 0,
            window,
        };
        core_reset(&mut model);
        Ok(model)
    }

    /// Samples the outputs for one bus cycle, then advances model state.
    pub fn tick(&mut self, input: Input) -> Output {
        if input.reset {
            self.ports.fill(BusState::default());
            core_reset(self);
        }
        let mut state = self.ports[0];
        let mut out = Output::default();
        core_before(self, &input, &mut out);
        bus_tick(self, &mut state, &input, &mut out);
        self.ports[0] = state;
        if !input.reset {
            core_after(self, &input, &out);
        }
        self.cycle = self.cycle.wrapping_add(1);
        out
    }

    /// Returns the number of elapsed model clocks.
    pub fn cycle(&self) -> u64 {
        self.cycle
    }

    /// Reads a right-justified value through the bus at the supplied byte offset.
    pub fn read(&mut self, offset: u32, bytes: u32) -> (u32, Status) {
        let mut value = 0;
        let status = self.transfer(false, offset, bytes, &mut value);
        (value, status)
    }

    /// Writes a right-justified value through the bus at the supplied byte offset.
    pub fn write(&mut self, offset: u32, bytes: u32, mut value: u32) -> Status {
        self.transfer(true, offset, bytes, &mut value)
    }

    /// Inspects a word by absolute byte address without consuming data or advancing the clock.
    pub fn peek(&mut self, address: u32) -> (u32, Status) {
        let mut value = 0;
        let status = read_word(self, address, 15, false, &mut value);
        (value, status)
    }

    fn transfer(&mut self, write: bool, offset: u32, bytes: u32, value: &mut u32) -> Status {
        let size = match bytes {
            1 => 0,
            2 => 1,
            4 => 2,
            _ => return STATUS_ACCESS_ERROR,
        };
        let address = u64::from(self.config.base_addr) + u64::from(offset);
        let mask = lanes(address, size);
        if mask == 0 || (write && bytes < 4 && *value >= (1 << (8 * bytes))) {
            return STATUS_ACCESS_ERROR;
        }
        let shift = 8 * (address & 3);
        let mut data = if write { *value << shift } else { 0 };
        let status = drive_transfer(self, write, address as u32, size, mask, &mut data);
        if status == STATUS_OK && !write {
            *value = (data & byte_mask(mask)) >> shift;
        }
        status
    }
}
