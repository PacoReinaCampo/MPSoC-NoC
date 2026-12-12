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

// Package peripheral_design models the NoC peripheral on BB.
package peripheral_design

import "fmt"

// Status is the result of an MMIO or blocking bus transaction.
type Status uint32

const (
	StatusOK          = 0
	StatusAccessError = 2
	StatusDecodeError = 3
	StatusTimeout     = 4
)

// Config controls the address window, bus timing, and peripheral capacity.
type Config struct {
	BaseAddr      uint32
	WaitStates    uint32
	IDWidth       uint32
	Timeout       uint32
	WordAddressed bool
	MeshX         uint32
	MeshY         uint32
}

// A 32-byte register bank per mesh tile, in row-major order.

const (
	NoCTileStride = 32
	NoCTxData     = 0
	NoCTxDest     = 4
	NoCCommand    = 8
	NoCRxData     = 12
	NoCRxSource   = 16
	NoCStatus     = 20
	NoCIRQEnable  = 24
	NoCNodeInfo   = 28
)

// Input models pER_ADDR is a 14-bit halfword address. PER_WE has one bit per byte lane.
type Input struct {
	Reset   bool
	PerEn   bool
	PerAddr uint32
	PerDIn  uint32
	PerWE   uint32
}

// Output contains the observed signals for a bus cycle.
type Output struct {
	PerDOut  uint16
	PerError bool
	IRQ      bool
}

const (
	maxNocSnapshots = 256
)

type busState struct {
	snapshot     bool
	staged       bool
	snapshotAddr uint32
	stagedAddr   uint32
	high         uint16
	low          uint16
	rxHigh       [256]uint16
}

const (
	LOCAL     = 0
	EAST      = 1
	WEST      = 2
	NORTH     = 3
	SOUTH     = 4
	portCount = 5
	maxTiles  = 256
)

type packet struct {
	valid       bool
	source      uint32
	destination uint32
	data        uint32
}

type tileState struct {
	slots     [5]packet
	txData    uint32
	rxData    uint32
	txDest    uint32
	rxSource  uint32
	grant     uint32
	irqEnable bool
	received  bool
}

type coreState struct {
	tiles [256]tileState
	count uint32
}

// Model holds the peripheral and bus state.
type Model struct {
	config Config
	core   coreState
	ports  []busState
	cycle  uint64
	window uint64
}

// Expand four byte enables to the corresponding little-endian data lanes.
func byteMask(strobe uint32) uint32 {
	var mask uint32
	for lane := uint32(0); lane < 4; lane++ {
		if strobe&(1<<lane) != 0 {
			mask |= 0xff << (8 * lane)
		}
	}
	return mask
}

// Convert a naturally aligned size code into a nonzero byte-lane mask.
func lanes(address uint64, size uint32) uint32 {
	if size > 2 || address > 0xffffffff {
		return 0
	}
	var bytes uint32 = 1 << size
	if address&uint64(bytes-1) != 0 {
		return 0
	}
	return (1<<bytes - 1) << (address & 3)
}

func coreInit(m *Model) bool {
	if m.config.MeshX == 0 || m.config.MeshX > 16 || m.config.MeshY == 0 || m.config.MeshY > 16 {
		return false
	}
	m.core.count = m.config.MeshX * m.config.MeshY
	m.window = uint64(m.core.count * NoCTileStride)
	return true
}

func coreReset(m *Model) {
	m.core.tiles = [256]tileState{}
}

func coreRead(m *Model, offset uint32, strobe uint32, commit bool, value *uint32) Status {
	node := offset / NoCTileStride
	t := &m.core.tiles[node]
	switch offset % NoCTileStride {
	case NoCTxData:
		*value = t.txData
	case NoCTxDest:
		*value = t.txDest
	case NoCCommand:
		*value = 0
	case NoCRxData:
		if t.received {
			*value = t.rxData
		} else {
			*value = 0
		}
		if commit && strobe != 0 {
			t.received = false
		}
	case NoCRxSource:
		*value = t.rxSource
	case NoCStatus:
		*value = uint32(int(bit(!t.slots[LOCAL].valid)) | int(bit(t.received))<<1)
	case NoCIRQEnable:
		*value = bit(t.irqEnable)
	case NoCNodeInfo:
		*value = node | m.config.MeshX<<8 | m.config.MeshY<<16
	}
	return StatusOK
}

func coreWrite(m *Model, offset uint32, strobe uint32, data uint32, commit bool) Status {
	if strobe == 0 {
		return StatusOK
	}
	node := offset / NoCTileStride
	t := &m.core.tiles[node]
	var old uint32
	coreRead(m, offset, 15, false, &old)
	mask := byteMask(strobe)
	value := old&^mask | data&mask
	switch offset % NoCTileStride {
	case NoCTxData:
		if commit {
			t.txData = value
		}
	case NoCTxDest:
		if value >= m.core.count {
			return StatusAccessError
		}
		if commit {
			t.txDest = value
		}
	case NoCCommand:
		if value&1 != 0 {
			if t.slots[LOCAL].valid {
				return StatusAccessError
			}
			local := packet{valid: true, source: node, destination: t.txDest, data: t.txData}
			if commit {
				t.slots[LOCAL] = local
			}
		}
	case NoCIRQEnable:
		if commit {
			t.irqEnable = value&1 != 0
		}
	default:
		return StatusAccessError
	}
	return StatusOK
}

func coreBefore(m *Model, i *Input, o *Output) {
	for node := uint32(0); node < m.core.count; node++ {
		t := &m.core.tiles[node]
		o.IRQ = o.IRQ || t.irqEnable && t.received
	}
}

// Route along X before Y. Return the neighbor and its directional input slot.
func route(width uint32, node uint32, dest uint32, direction *uint32) uint32 {
	x := node % width
	destX := dest % width
	if destX > x {
		*direction = EAST
		return node + 1
	}
	if destX < x {
		*direction = WEST
		return node - 1
	}
	if dest > node {
		*direction = NORTH
		return node + width
	}
	if dest < node {
		*direction = SOUTH
		return node - width
	}
	*direction = LOCAL
	return node
}

// Use one post-MMIO snapshot so a flit moves at most one hop per edge.
func coreAfter(m *Model, i *Input, o *Output) {

	var snapshot [256]tileState
	count := m.core.count
	copy(snapshot[:], m.core.tiles[:])
	for node := uint32(0); node < count; node++ {
		t := &m.core.tiles[node]
		for offset := uint32(0); offset < portCount; offset++ {
			port := (snapshot[node].grant + offset) % portCount
			p := snapshot[node].slots[port]
			if !p.valid {
				continue
			}
			var direction uint32
			neighbor := route(m.config.MeshX, node, p.destination, &direction)
			if direction == LOCAL {
				if snapshot[node].received {
					continue
				}
				t.received = true
				t.rxData = p.data
				t.rxSource = p.source
			} else {
				if snapshot[neighbor].slots[direction].valid {
					continue
				}
				m.core.tiles[neighbor].slots[direction] = p
			}
			t.slots[port].valid = false
			t.grant = (port + 1) % portCount
			break
		}
	}
}

// Preserve a high-half snapshot across the two beats of a word read.
func busTick(m *Model, s *busState, i *Input, o *Output) {
	if i.Reset || !i.PerEn {
		return
	}
	if i.PerAddr >= 16384 || i.PerWE > 3 || i.PerDIn > 0xffff {
		o.PerError = true
		return
	}
	address := i.PerAddr << 1
	word := address &^ uint32(0x3)
	half := address & 2
	shift := 8 * half
	var data uint32
	var status Status = StatusOK
	// Keep an independent popped mailbox snapshot for each tile.
	if inWindow(m, address) {
		offset := word - m.config.BaseAddr
		if offset%NoCTileStride == NoCRxData && i.PerWE == 0 {
			tile := offset / NoCTileStride
			if half != 0 {
				o.PerDOut = s.rxHigh[tile]
			} else {
				readWord(m, word, 15, true, &data)
				s.rxHigh[tile] = uint16(data >> 16)
				o.PerDOut = uint16(data)
			}
			return
		}
	}
	if i.PerWE != 0 {
		s.snapshot = false
		status = writeWord(m, address, i.PerWE<<half, i.PerDIn<<shift)
	} else if half != 0 && s.snapshot && s.snapshotAddr == word {
		o.PerDOut = s.high
		s.snapshot = false
	} else {
		status = readWord(m, word, 15, half == 0, &data)
		o.PerDOut = uint16(data >> shift)
		s.snapshot = half == 0 && status == StatusOK
		s.snapshotAddr = word
		s.high = uint16(data >> 16)
	}
	o.PerError = status != StatusOK
}

// DefaultConfig returns the reference configuration for this model.
func DefaultConfig() Config {
	var options Config
	options.BaseAddr = 0x180
	options.IDWidth = 4
	options.Timeout = 32
	options.MeshX = 2
	options.MeshY = 2
	return options
}

// Keep unmapped addresses distinct from access errors for protocols with both codes.
func inWindow(m *Model, address uint32) bool {
	return address >= m.config.BaseAddr && uint64(address-m.config.BaseAddr) < m.window
}

func readWord(m *Model, address uint32, strobe uint32, commit bool, value *uint32) Status {
	*value = 0
	if !inWindow(m, address) {
		return StatusDecodeError
	}
	if strobe > 15 {
		return StatusAccessError
	}
	offset := (address - m.config.BaseAddr) &^ uint32(0x3)
	status := coreRead(m, offset, strobe, commit, value)
	*value &= byteMask(strobe)
	return status
}

func accessWord(m *Model, address uint32, strobe uint32, data uint32, commit bool) Status {
	if !inWindow(m, address) {
		return StatusDecodeError
	}
	if strobe > 15 {
		return StatusAccessError
	}
	offset := (address - m.config.BaseAddr) &^ uint32(0x3)
	return coreWrite(m, offset, strobe, data, commit)
}

func writeWord(m *Model, address uint32, strobe uint32, data uint32) Status {
	return accessWord(m, address, strobe, data, true)
}

// Cycle returns the number of completed model clocks.
func (m *Model) Cycle() uint64 {
	return m.cycle
}

// Tick samples the outputs for the current bus cycle and then advances one clock.
func (m *Model) Tick(i Input) Output {
	reset := i.Reset
	s := &m.ports[0]
	if reset {
		for k := range m.ports {
			m.ports[k] = busState{}
		}
		coreReset(m)
	}
	var o Output
	coreBefore(m, &i, &o)
	busTick(m, s, &i, &o)
	if !reset {
		coreAfter(m, &i, &o)
	}
	m.cycle++
	return o
}

func (m *Model) transfer(write bool, offset uint32, bytes uint32, value *uint32) Status {
	if m == nil || value == nil || bytes != 1 && bytes != 2 && bytes != 4 {
		return StatusAccessError
	}
	address := uint64(m.config.BaseAddr) + uint64(offset)
	var size uint32
	if bytes == 4 {
		size = 2
	} else {
		size = bytes - 1
	}
	mask := lanes(address, size)
	if mask == 0 || write && bytes < 4 && *value > 1<<(8*bytes)-1 {
		return StatusAccessError
	}
	shift := uint32(8 * (address & 3))
	var data uint32
	if write {
		data = *value << shift
	} else {
		data = 0
	}
	status := driveTransfer(m, write, uint32(address), size, mask, &data)
	if status == StatusOK && !write {
		*value = data & byteMask(mask) >> shift
	}
	return status
}

func driveTransfer(m *Model, write bool, address uint32, size uint32, mask uint32, value *uint32) Status {
	var i Input
	word := address &^ uint32(0x3)
	var start uint32
	if size == 2 {
		start = 0
	} else {
		start = address & 2 / 2
	}
	var end uint32
	if size == 2 {
		end = 2
	} else {
		end = start + 1
	}
	var result uint32
	i.PerEn = true
	for half := start; half < end; half++ {
		i.PerAddr = word>>1 + half
		if write {
			i.PerWE = mask >> (2 * half) & 3
		} else {
			i.PerWE = 0
		}
		i.PerDIn = *value >> (16 * half) & 65535
		o := m.Tick(i)
		if o.PerError {
			return StatusAccessError
		}
		result |= uint32(o.PerDOut) << (16 * half)
	}
	if !write {
		*value = result
	}
	return StatusOK
}

const addressLimit = 0x8000

// New validates the configuration and creates an independent model.
func New(c Config) (*Model, error) {
	m := &Model{config: c}
	if c.BaseAddr%4 != 0 || c.IDWidth < 1 || c.IDWidth > 16 || c.Timeout == 0 ||
		!coreInit(m) || uint64(c.BaseAddr)+m.window > addressLimit {
		return nil, fmt.Errorf("invalid NoC/BB configuration")
	}
	m.ports = make([]busState, 1)
	coreReset(m)
	return m, nil
}

// Read performs a blocking bus transfer at a byte offset from the base address.
// Drive the bus with Tick for cycle-level control. Read assumes an idle bus.
func (m *Model) Read(offset uint32, bytes uint32) (uint32, Status) {
	var value uint32
	status := m.transfer(false, offset, bytes, &value)
	return value, status
}

// Write performs a blocking bus transfer with right-justified data.
func (m *Model) Write(offset uint32, bytes uint32, value uint32) Status {
	return m.transfer(true, offset, bytes, &value)
}

// Peek inspects a full MMIO word without side effects or advancing the clock.
func (m *Model) Peek(address uint32) (uint32, Status) {
	var value uint32
	status := readWord(m, address, 15, false, &value)
	return value, status
}

// bit encodes a hardware flag in a register or signal word.
func bit(value bool) uint32 {
	if value {
		return 1
	}
	return 0
}
