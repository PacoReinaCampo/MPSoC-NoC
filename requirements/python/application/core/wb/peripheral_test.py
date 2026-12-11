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

"""Exercise the NoC tile bus, mesh, and receive interrupts over Wishbone."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "wb"))
from peripheral_design import PeripheralDesign


def run_case(model, cycles):
    for cycle, (inputs, expected) in enumerate(cycles, 1):
        actual = model.tick(**inputs)
        for pin, value in expected.items():
            assert actual[pin] == value, (
                f"Cycle {cycle}, {pin}: expected {value}, got {actual[pin]}"
            )
    return len(cycles)


def main():
    total = 0

    # 2 by 2 mesh.
    model = PeripheralDesign(mesh_x=2, mesh_y=2)
    cycles = [

        # Reset and inspect the tile geometry and interrupt state.
        (dict(rst_i=1),
         dict()),
        (dict(rst_i=1),
         dict()),
        (dict(),
         dict(irq=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=124),
         dict(ack_o=1, err_o=0, dat_o=0x20203)),
        (dict(cyc_i=1, stb_i=1, adr_i=116),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=120, dat_i=1),
         dict(ack_o=1, err_o=0)),

        # Fill the diagonal path and reject injection while the source is busy.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=3),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0x9abcdef0),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=3),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0x76543210),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=3),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0xdeadbeef),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=3),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0x1357ace0),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=20),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=0, err_o=1)),

        # Drain the destination mailbox and verify ordering, source, and IRQ.
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=116),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, adr_i=112),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=108),
         dict(ack_o=1, err_o=0, dat_o=0x9abcdef0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=116),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, adr_i=112),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=108),
         dict(ack_o=1, err_o=0, dat_o=0x76543210)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=116),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, adr_i=112),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=108),
         dict(ack_o=1, err_o=0, dat_o=0xdeadbeef)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=116),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, adr_i=112),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=108),
         dict(ack_o=1, err_o=0, dat_o=0x1357ace0)),
        (dict(),
         dict(irq=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=108),
         dict(ack_o=1, err_o=0, dat_o=0)),

        # Report invalid destinations, read-only registers, and unmapped addresses.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=4),
         dict(ack_o=0, err_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=4),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=20, dat_i=3),
         dict(ack_o=0, err_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=128),
         dict(ack_o=0, err_o=1, dat_o=0)),

        # Send in the reverse direction and deliver a local flit.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=100),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=96, dat_i=0xa5bad00d),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=104, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=3)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0xa5bad00d)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=36, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=32, dat_i=0x55aa1122),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=40, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=48),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=44),
         dict(ack_o=1, err_o=0, dat_o=0x55aa1122)),

        # Route three contenders to one destination and release the blocked mailboxes.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0x10001000),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=36),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=32, dat_i=0x20002000),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=40, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=68),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=64, dat_i=0x30003000),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=72, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0x10001000)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0x20002000)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=2)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0x30003000)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),

        # Reset with traffic in flight.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=68),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=64, dat_i=0xaaaaaaaa),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=72, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(rst_i=1),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=20),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=64),
         dict(ack_o=1, err_o=0, dat_o=0)),
    ]
    total += run_case(model, cycles)

    # 3 by 2 mesh.
    model = PeripheralDesign(mesh_x=3, mesh_y=2)
    cycles = [

        # Discover the configured mesh and enable the far endpoint interrupt.
        (dict(rst_i=1),
         dict(irq=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=188),
         dict(ack_o=1, err_o=0, dat_o=0x20305)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=184, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=180),
         dict(ack_o=1, err_o=0, dat_o=1)),

        # Send from the origin and verify the endpoint mailbox and interrupt.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=5),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0xfedc1234),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=176),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=172),
         dict(ack_o=1, err_o=0, dat_o=0xfedc1234)),
        (dict(),
         dict(irq=0)),

        # Route back to the origin and check the edge of the register window.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=164),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=160, dat_i=0xaabbccdd),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=168, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=5)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0xaabbccdd)),
        (dict(cyc_i=1, stb_i=1, adr_i=20),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=6),
         dict(ack_o=0, err_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=220),
         dict(ack_o=0, err_o=1, dat_o=0)),
    ]
    total += run_case(model, cycles)

    # 1 by 1 mesh.
    model = PeripheralDesign(mesh_x=1, mesh_y=1)
    cycles = [

        # Discover the configured mesh and enable the far endpoint interrupt.
        (dict(rst_i=1),
         dict(irq=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=28),
         dict(ack_o=1, err_o=0, dat_o=0x10100)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=24, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=20),
         dict(ack_o=1, err_o=0, dat_o=1)),

        # Send from the origin and verify the endpoint mailbox and interrupt.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0xfedc1234),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(),
         dict(irq=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0xfedc1234)),
        (dict(),
         dict(irq=0)),

        # Route back to the origin and check the edge of the register window.
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, dat_i=0xaabbccdd),
         dict(ack_o=1, err_o=0)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=8, dat_i=1),
         dict(ack_o=1, err_o=0)),
        (dict(),
         dict()),
        (dict(),
         dict()),
        (dict(cyc_i=1, stb_i=1, adr_i=16),
         dict(ack_o=1, err_o=0, dat_o=0)),
        (dict(cyc_i=1, stb_i=1, adr_i=12),
         dict(ack_o=1, err_o=0, dat_o=0xaabbccdd)),
        (dict(cyc_i=1, stb_i=1, adr_i=20),
         dict(ack_o=1, err_o=0, dat_o=1)),
        (dict(cyc_i=1, stb_i=1, we_i=1, adr_i=4, dat_i=1),
         dict(ack_o=0, err_o=1)),
        (dict(cyc_i=1, stb_i=1, adr_i=60),
         dict(ack_o=0, err_o=1, dat_o=0)),
    ]
    total += run_case(model, cycles)

    print(f"Wishbone NoC passed {total} cycles.")


if __name__ == "__main__":
    main()
