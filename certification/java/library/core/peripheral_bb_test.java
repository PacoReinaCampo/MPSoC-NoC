// Copyright (c) 2020-2024 by the author(s)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
// Author(s):
// Paco Reina Campo <pacoreinacampo@queenfield.tech>

import bb.peripheral_design;

public final class peripheral_bb_test {
  private static final long BASE = 384;
  private final peripheral_design core = new peripheral_design();
  private final peripheral_design.Bus bus = new peripheral_design.Bus(core);

  private static void check(boolean outcome, String description) {
    if (!outcome) {
      throw new AssertionError(description);
    }
  }

  private long transfer(long address, boolean write, long value, int strobe) {
    return transfer(bus, address, write, value, strobe);
  }

  private static long transfer(peripheral_design.Bus bus, long address, boolean write, long value, int strobe) {
    long data = 0;
    for (int half = 0; half < 2; half++) {
      int lanes = (strobe >>> (half * 2)) & 3;
      if (!write || lanes != 0) {
        peripheral_design.Bus.Output response = bus.tick(true, (int) (address / 2 + half),
            (int) (value >>> (half * 16)) & 65535, write ? lanes : 0, false);
        check(response.code == peripheral_design.OKAY, "BackBone halfword access");
        data |= (long) response.data << (half * 16);
      }
    }
    return data;
  }

  private long read(long offset) {
    return transfer(BASE + offset, false, 0, 15);
  }

  private void write(long offset, long data) {
    transfer(BASE + offset, true, data, 15);
  }

  private void idle(int cycles) {
    for (int i = 0; i < cycles; i++) {
      bus.tick(false, 0, 0, 0, false);
    }
  }

  private void certify() {
    check(read(28) == 0x20200, "Mesh configuration");
    write(3 * 32 + 24, 1);
    write(4, 3);
    write(0, 0x12345678L);
    write(8, 1);
    idle(8);
    check(core.irq() && read(3 * 32 + 16) == 0, "Destination receives the source tile");
    check(read(3 * 32 + 12) == 0x12345678L && !core.irq(), "Mailbox delivery and consumption");
  }

  public static void main(String[] args) {
    new peripheral_bb_test().certify();
    System.out.println("NOC BB certification passed");
  }
}
