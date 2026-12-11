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
    # Initialize the register target and the APB4 interface state.
    def __init__(self, base_addr=0, timeout=32, wait_states=0):
        super().__init__(base_addr, timeout)
        if not isinstance(wait_states, int) or wait_states < 0:
            raise ValueError('Invalid wait state count')
        self.wait_states = wait_states
        self.pending = None

    # Latch SETUP controls and complete the register access in ACCESS after any configured wait states.
    def _target_tick(
        self,
        *,
        psel=False,
        penable=False,
        paddr=0,
        pwrite=False,
        pwdata=0,
        pstrb=0,
        pprot=0,
        presetn=True,
    ):
        if not presetn:
            self.pending = None
            self.reset_core()
        out = dict(pready=False, prdata=0, pslverr=False)
        if not presetn:
            return out
        if not psel:
            self.pending = None
        elif not penable:
            self.pending = (paddr, pwrite, pwdata, pstrb, pprot, self.wait_states)
        elif self.pending is not None:
            a, w, d, s, prot, wait = self.pending
            if wait:
                self.pending = (a, w, d, s, prot, wait - 1)
            else:
                out['pready'] = True
                try:
                    if (a, w, d, s, prot) != (paddr, pwrite, pwdata, pstrb, pprot):
                        raise BusAccessError('APB controls changed during access')
                    self.lanes(a, 2)
                    if w:
                        self.write_word(a, d, s)
                    else:
                        if s:
                            raise BusAccessError('PSTRB must be zero on reads')
                        out['prdata'] = self.read_word(a)
                except BusAccessError:
                    out['pslverr'] = True
                self.pending = None
        else:
            out.update(pready=True, pslverr=True)
        return out

    def reset(self):
        """Drive the bus reset for one cycle."""
        return self.tick(presetn=False)

    def _transfer(self, addr, code, mask, data):
        # The APB address selects a word. PSTRB selects the bytes of a write.
        setup = dict(psel=True, paddr=addr & ~3, pwrite=data is not None,
                     pwdata=data or 0, pstrb=mask if data is not None else 0)
        self.tick(**setup)
        for _ in range(self.timeout):
            out = self.tick(penable=True, **setup)
            if out['pready']:
                if out['pslverr']:
                    raise BusAccessError('APB4 PSLVERR response')
                return out['prdata']
        raise TimeoutError('APB4 access phase timed out')
