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


class PeripheralDesign(RegisterTarget):
    # Initialize the register target and the Wishbone interface state.
    def __init__(self, base_addr=0, timeout=32, wait_states=0, word_addressed=False):
        super().__init__(base_addr, timeout)
        if not isinstance(wait_states, int) or wait_states < 0:
            raise ValueError('Invalid wait state count')
        self.wait_states = wait_states
        self.word_addressed = word_addressed
        self.pending = None

    # Track the Classic cycle through wait states and terminate with ACK or ERR.
    def _target_tick(
        self,
        *,
        cyc_i=False,
        stb_i=False,
        we_i=False,
        adr_i=0,
        dat_i=0,
        sel_i=15,
        rst_i=False,
    ):
        if rst_i:
            self.pending = None
            self.reset_core()
        out = dict(ack_o=False, err_o=False, dat_o=0)
        if rst_i:
            return out
        request = cyc_i and stb_i
        if not request:
            self.pending = None
        elif self.pending is None:
            self.pending = (adr_i, we_i, dat_i, sel_i, self.wait_states)
        else:
            a, w, d, s, wait = self.pending
            if wait:
                self.pending = (a, w, d, s, wait - 1)
            else:
                try:
                    if (a, w, d, s) != (adr_i, we_i, dat_i, sel_i):
                        raise BusAccessError('WishBone request changed before termination')
                    a = a * 4 if self.word_addressed else a
                    self.lanes(a, 2)
                    if not 0 <= s <= 15:
                        raise BusAccessError('Invalid SEL')
                    if w:
                        self.write_word(a, d, s)
                    elif s:
                        out['dat_o'] = self.read_word(a, s)
                    else:
                        self.decode(a)
                    out['ack_o'] = True
                except BusAccessError:
                    out['err_o'] = True
                self.pending = None
        return out

    def reset(self):
        """Drive the bus reset for one cycle."""
        return self.tick(rst_i=True)

    def _transfer(self, addr, code, mask, data):
        # Keep CYC, STB, and the request stable until ACK or ERR terminates the cycle.
        aligned = addr & ~3
        address = aligned // 4 if self.word_addressed else aligned
        for _ in range(self.timeout):
            out = self.tick(cyc_i=True, stb_i=True, adr_i=address, sel_i=mask,
                            we_i=data is not None, dat_i=data or 0)
            if out['err_o']:
                raise BusAccessError('Wishbone ERR response')
            if out['ack_o']:
                return out['dat_o']
        raise TimeoutError('Wishbone cycle timed out')
