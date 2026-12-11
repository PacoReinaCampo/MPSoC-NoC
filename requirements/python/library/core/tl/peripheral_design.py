###################################################################################
## Copyright (c) 2022-2023 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
##                                                                               ##
###################################################################################

"""Cycle-based NoC with the same XY mesh and register map as the HDL model.

Call tick with the selected bus inputs. The bus and interrupt outputs reflect
the pre-edge state. An accepted access is applied before the mesh advances.
"""


# Each tile holds a 32-byte window. Write TX_DATA and TX_DEST, then write COMMAND bit 0.
# STATUS bits 0 and 1 report TX readiness and RX validity. Read RX_SOURCE before RX_DATA,
# because reading RX_DATA releases the one-entry mailbox.
TILE_STRIDE = 32
TX_DATA, TX_DEST, COMMAND, RX_DATA, RX_SOURCE, STATUS, IRQ_ENABLE, NODE_INFO = range(0, 32, 4)
LOCAL, EAST, WEST, NORTH, SOUTH = range(5)
PORT_COUNT = 5


class BusAccessError(ValueError):
    """An unmapped register address or an unsupported register access."""

    def __init__(self, message, decode=False):
        super().__init__(message)
        self.decode = decode


class NoCBus:
    """Shared memory-mapped endpoints and synchronous single-flit mesh."""

    def __init__(self, base_addr=0, *, mesh_x=2, mesh_y=2):
        if not all(isinstance(size, int) and 1 <= size <= 16 for size in (mesh_x, mesh_y)):
            raise ValueError('Each mesh dimension must be between 1 and 16')
        self.mesh_x = mesh_x
        self.mesh_y = mesh_y
        self.node_count = mesh_x * mesh_y
        self.window_size = TILE_STRIDE * self.node_count
        if not isinstance(base_addr, int) or not 0 <= base_addr <= 2**32 - self.window_size or base_addr % 4:
            raise ValueError('The tile register window must be word aligned and fit in the address space')
        self.base_addr = base_addr
        self.reset_core()

    def reset_core(self):
        self._inputs = [[None] * PORT_COUNT for _ in range(self.node_count)]
        self._received = [None] * self.node_count
        self._rx_source = [0] * self.node_count
        self._tx_data = [0] * self.node_count
        self._tx_dest = [0] * self.node_count
        self._irq_enable = [False] * self.node_count
        self._grant_start = [LOCAL] * self.node_count

    @property
    def irq(self):
        """Assert the interrupt while an enabled tile has a full receive mailbox."""
        return any(enabled and data is not None for enabled, data in zip(self._irq_enable, self._received))

    def decode(self, address):
        if not isinstance(address, int) or not self.base_addr <= address < self.base_addr + self.window_size:
            raise BusAccessError('Unmapped tile register address', decode=True)
        tile, byte_offset = divmod(address - self.base_addr, TILE_STRIDE)
        return tile, byte_offset & ~3

    @staticmethod
    def lanes(address, size):
        """Return byte lanes for a naturally aligned byte, halfword, or word."""
        if (not isinstance(size, int) or size not in (0, 1, 2) or not isinstance(address, int)
                or not 0 <= address <= 0xFFFFFFFF or address % (1 << size)):
            raise BusAccessError('Unsupported transfer size or alignment')
        return ((1 << (1 << size)) - 1) << (address & 3)

    @staticmethod
    def byte_mask(strobe):
        if not isinstance(strobe, int) or not 0 <= strobe <= 15:
            raise BusAccessError('Invalid byte enable')
        return sum(0xFF << (8 * lane) for lane in range(4) if strobe & (1 << lane))

    def peek(self, tile, offset):
        """Read a register value without consuming a packet."""
        if offset == TX_DATA:
            return self._tx_data[tile]
        if offset == TX_DEST:
            return self._tx_dest[tile]
        if offset == RX_DATA:
            return self._received[tile] or 0
        if offset == RX_SOURCE:
            return self._rx_source[tile]
        if offset == STATUS:
            return int(self._inputs[tile][LOCAL] is None) | (int(self._received[tile] is not None) << 1)
        if offset == IRQ_ENABLE:
            return int(self._irq_enable[tile])
        if offset == NODE_INFO:
            return tile | (self.mesh_x << 8) | (self.mesh_y << 16)
        return 0

    def read_word(self, address, lanes=15, *, commit=True):
        tile, offset = self.decode(address)
        value = self.peek(tile, offset) & self.byte_mask(lanes)
        if commit and lanes and offset == RX_DATA:
            self._received[tile] = None
        return value

    def write_word(self, address, data, strobe=15, *, commit=True):
        tile, offset = self.decode(address)
        mask = self.byte_mask(strobe)
        if not isinstance(data, int) or not 0 <= data <= 0xFFFFFFFF:
            raise BusAccessError('Invalid write data')
        if not mask:
            return
        value = (self.peek(tile, offset) & ~mask) | (data & mask)
        if offset == TX_DATA:
            if commit:
                self._tx_data[tile] = value
        elif offset == TX_DEST:
            if value >= self.node_count:
                raise BusAccessError('Destination tile is outside the mesh')
            if commit:
                self._tx_dest[tile] = value
        elif offset == COMMAND:
            if value & 1:
                if self._inputs[tile][LOCAL] is not None:
                    raise BusAccessError('The local injection slot is busy')
                if commit:
                    self._inputs[tile][LOCAL] = (tile, self._tx_dest[tile], self._tx_data[tile])
        elif offset == IRQ_ENABLE:
            if commit:
                self._irq_enable[tile] = bool(value & 1)
        else:
            raise BusAccessError('Read-only tile register')

    def route(self, tile, destination):
        """Route in X before Y, with north increasing the Y coordinate."""
        x = tile % self.mesh_x
        target_x = destination % self.mesh_x
        if target_x > x:
            return EAST, tile + 1
        if target_x < x:
            return WEST, tile - 1
        if destination > tile:
            return NORTH, tile + self.mesh_x
        if destination < tile:
            return SOUTH, tile - self.mesh_x
        return LOCAL, tile

    def tick_mesh(self):
        # Snapshot after MMIO. Each router grants one eligible input, and packets move at most one hop.
        inputs = [slots.copy() for slots in self._inputs]
        received = self._received.copy()
        for tile, slots in enumerate(inputs):
            for offset in range(PORT_COUNT):
                port = (self._grant_start[tile] + offset) % PORT_COUNT
                packet = slots[port]
                if packet is None:
                    continue
                source, destination, data = packet
                direction, neighbor = self.route(tile, destination)
                if direction == LOCAL:
                    if received[tile] is not None:
                        continue
                    self._received[tile] = data
                    self._rx_source[tile] = source
                else:
                    # A directional input has exactly one upstream writer.
                    if inputs[neighbor][direction] is not None:
                        continue
                    self._inputs[neighbor][direction] = packet
                self._inputs[tile][port] = None
                self._grant_start[tile] = (port + 1) % PORT_COUNT
                break


PUT_FULL_DATA, PUT_PARTIAL_DATA, GET = 0, 1, 4
ACCESS_ACK, ACCESS_ACK_DATA = 0, 1


class NoCTileLink(NoCBus):
    # Initialize the NoC mesh and the TileLink UL interface state.
    def __init__(self, base_addr=0, source_width=4, *, mesh_x=2, mesh_y=2):
        super().__init__(base_addr, mesh_x=mesh_x, mesh_y=mesh_y)
        if not isinstance(source_width, int) or not 1 <= source_width <= 16:
            raise ValueError('TileLink source width must be between 1 and 16')
        self.source_width = source_width
        self.response = None

    # Validate an A-channel request and keep the D-channel response stable until accepted.
    def tick(
        self,
        *,
        a_valid=False,
        a_opcode=GET,
        a_param=0,
        a_size=2,
        a_source=0,
        a_address=0,
        a_mask=15,
        a_data=0,
        a_corrupt=False,
        d_ready=False,
        reset=False,
    ):
        if reset:
            self.response = None
            self.reset_core()
        out = dict(a_ready=not reset and self.response is None,
                   d_valid=self.response is not None, d_opcode=ACCESS_ACK,
                   d_param=0, d_size=0, d_source=0, d_sink=0, d_denied=False,
                   d_data=0, d_corrupt=False)
        out['irq'] = self.irq
        if self.response is not None:
            out.update(self.response)
        if reset:
            return out
        if out['d_valid'] and d_ready:
            self.response = None
        if a_valid and out['a_ready']:
            data, denied = 0, False
            is_get = a_opcode == GET
            try:
                lanes = self.lanes(a_address, a_size)
                if (a_param or a_corrupt or not 0 <= a_mask <= 15
                        or not 0 <= a_source < 1 << self.source_width):
                    raise BusAccessError('Invalid or corrupt A channel request')
                if a_opcode in (GET, PUT_FULL_DATA) and a_mask != lanes:
                    raise BusAccessError('Invalid full-transfer mask')
                if a_opcode == PUT_PARTIAL_DATA and a_mask & ~lanes:
                    raise BusAccessError('Partial mask outside transfer lanes')
                if is_get:
                    data = self.read_word(a_address, lanes)
                elif a_opcode in (PUT_FULL_DATA, PUT_PARTIAL_DATA):
                    self.write_word(a_address, a_data, a_mask)
                else:
                    raise BusAccessError('Unsupported TL-UL opcode')
            except BusAccessError:
                denied = True
            self.response = dict(d_opcode=ACCESS_ACK_DATA if is_get else ACCESS_ACK,
                                 d_size=a_size, d_source=a_source, d_denied=denied,
                                 d_data=data, d_corrupt=denied and is_get)
        self.tick_mesh()
        return out


PeripheralDesign = NoCTileLink
