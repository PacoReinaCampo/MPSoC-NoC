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

"""Self-test for the BackBone bus functional model."""

from pathlib import Path
import sys

# Load the matching library from the repository, independent of the current directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'bfm' / 'bb'))

from peripheral_design import BusAccessError, PeripheralDesign


def self_test():
    bus = PeripheralDesign(base_addr=384, timeout=8)
    bus.reset()
    assert bus.read(0) == 0

    # Check word transfers, natural byte lanes, halfwords, and neighboring registers.
    bus.write(0, 0x12345678)
    bus.write(4, 0xDEADBEEF)
    bus.write(1, 0xAB, size=1)
    bus.write(2, 0xCDEF, size=2)
    assert bus.read(0) == 0xCDEFAB78
    assert bus.read(1, size=1) == 0xAB
    assert bus.read(2, size=2) == 0xCDEF
    assert bus.read(4) == 0xDEADBEEF

    # Reject misalignment before driving the bus.
    cycle = bus.cycle
    try:
        bus.read(1, size=2)
    except BusAccessError:
        pass
    else:
        raise AssertionError('Misaligned read was accepted')
    assert bus.cycle == cycle

    # BackBone has no error or wait response. Unselected reads return zero.
    assert bus.read(32) == 0
    bus.bind(lambda signals: {'per_dout': 0xBBCC if signals['per_addr'] & 1 else 0xDDEE})
    assert bus.read(0) == 0xBBCCDDEE
    bus.bind()

    bus.reset()
    assert bus.read(0) == bus.read(4) == 0
    print('BackBone BFM tests passed')


if __name__ == '__main__':
    self_test()
