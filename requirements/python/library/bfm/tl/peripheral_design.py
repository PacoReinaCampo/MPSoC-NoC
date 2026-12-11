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

"""Cycle-based bus functional model patterned on the UART core adapter.

Use read, write, or tick to drive the bus. The default target has eight
little-endian 32-bit registers at base_addr. Bind a callable taking a signal
dictionary and returning a response dictionary to drive a different target.
Each call to tick advances one clock. A callback must handle omitted idle inputs.
"""


class BusAccessError(Exception):
    """Report map errors separately from rejected accesses and timeouts."""

    def __init__(self, message, decode=False):
        super().__init__(message)
        self.decode = decode


class RegisterTarget:
    """Shared address decoding, byte enables, and master transaction framing."""

    def __init__(self, base_addr=0, timeout=32):
        if not isinstance(base_addr, int) or not 0 <= base_addr <= 0xFFFFFFE0 or base_addr % 4:
            raise ValueError('The target register window must be aligned and fit in the address space')
        if not isinstance(timeout, int) or timeout < 1:
            raise ValueError('The timeout must be a positive cycle count')
        self.base_addr = base_addr
        self.timeout = timeout
        self.cycle = 0
        self._driver = None
        self.reset_core()

    def bind(self, driver=None):
        """Bind an external clock callback, or restore the local register target."""
        if driver is not None and not callable(driver):
            raise TypeError('The bus callback must be callable')
        self._driver = driver

    def tick(self, **signals):
        """Drive a cycle and return the target outputs sampled before its edge."""
        self.cycle += 1
        if self._driver is None:
            return self._target_tick(**signals)
        return self._driver(signals)

    def read(self, offset, size=4):
        """Read an unsigned value of 1, 2, or 4 bytes at a byte offset."""
        addr, code, mask, shift = self._transfer_fields(offset, size)
        word = self._transfer(addr, code, mask, None)
        return (word >> shift) & ((1 << (8 * size)) - 1)

    def write(self, offset, data, size=4):
        """Place an unshifted value on the byte lanes selected by its address."""
        addr, code, mask, shift = self._transfer_fields(offset, size)
        if not isinstance(data, int) or not 0 <= data < 1 << (8 * size):
            raise ValueError('Write data does not fit the requested size')
        self._transfer(addr, code, mask, data << shift)

    def _transfer_fields(self, offset, size):
        if (not isinstance(offset, int) or offset < 0
                or not isinstance(size, int) or size not in (1, 2, 4)):
            raise ValueError('Expected a nonnegative byte offset and a size of 1, 2, or 4')
        addr = self.base_addr + offset
        code = (1, 2, 4).index(size)
        return addr, code, self.lanes(addr, code), 8 * (addr & 3)

    def reset_core(self):
        self._registers = [0] * 8

    def decode(self, address):
        if not isinstance(address, int) or not self.base_addr <= address < self.base_addr + 32:
            raise BusAccessError('Unmapped register address', decode=True)
        return (address - self.base_addr) // 4

    @staticmethod
    def lanes(address, size):
        """Select natural byte lanes from a byte address and the protocol size code."""
        if (not isinstance(size, int) or size not in (0, 1, 2) or not isinstance(address, int)
                or not 0 <= address <= 0xFFFFFFFF or address % (1 << size)):
            raise BusAccessError('Unsupported transfer size or alignment')
        return ((1 << (1 << size)) - 1) << (address & 3)

    @staticmethod
    def byte_mask(strobe):
        if not isinstance(strobe, int) or not 0 <= strobe <= 15:
            raise BusAccessError('Invalid byte enable')
        return sum(0xFF << (8 * lane) for lane in range(4) if strobe & (1 << lane))

    def read_word(self, address, lanes=15):
        return self._registers[self.decode(address)] & self.byte_mask(lanes)

    def write_word(self, address, data, strobe=15):
        index = self.decode(address)
        mask = self.byte_mask(strobe)
        if not isinstance(data, int) or not 0 <= data <= 0xFFFFFFFF:
            raise BusAccessError('Invalid write data')
        self._registers[index] = (self._registers[index] & ~mask) | (data & mask)


PUT_FULL_DATA, PUT_PARTIAL_DATA, GET = 0, 1, 4
ACCESS_ACK, ACCESS_ACK_DATA = 0, 1


class PeripheralDesign(RegisterTarget):
    # Initialize the register target and the TileLink UL interface state.
    def __init__(self, base_addr=0, timeout=32, source_width=4):
        super().__init__(base_addr, timeout)
        if not isinstance(source_width, int) or not 1 <= source_width <= 16:
            raise ValueError('TileLink source width must be between 1 and 16')
        self.source_width = source_width
        self.response = None

    # Validate an A-channel request and keep the D-channel response stable until accepted.
    def _target_tick(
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
        return out

    def reset(self):
        """Drive the bus reset for one cycle."""
        return self.tick(reset=True)

    def _transfer(self, addr, code, mask, data):
        # Hold the A request until accepted, then verify the matching D response.
        request = dict(a_valid=True, a_address=addr, a_size=code, a_mask=mask,
                       a_opcode=GET if data is None else PUT_FULL_DATA, a_data=data or 0, a_source=0)
        for _ in range(self.timeout):
            if self.tick(**request)['a_ready']:
                break
        else:
            raise TimeoutError('TileLink A request timed out')
        for _ in range(self.timeout):
            out = self.tick(d_ready=True)
            if out['d_valid']:
                opcode = ACCESS_ACK_DATA if data is None else ACCESS_ACK
                if (out['d_denied'] or out['d_corrupt'] or out['d_source'] != 0
                        or out['d_opcode'] != opcode or out['d_size'] != code):
                    raise BusAccessError('Unexpected TileLink D response')
                return out['d_data']
        raise TimeoutError('TileLink D response timed out')
