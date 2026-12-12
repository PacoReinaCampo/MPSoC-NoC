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

import ahb4.peripheral_design;

public final class peripheral_ahb4_test {
  private static final long BASE = 0;
  private final peripheral_design core = new peripheral_design();
  private final peripheral_design.Bus bus = new peripheral_design.Bus(core, 1);

  private static void check(boolean outcome, String description) {
    if (!outcome) {
      throw new AssertionError(description);
    }
  }

  private long transfer(long address, boolean write, long value, int strobe) {
    return transfer(bus, address, write, value, strobe);
  }

  private static long transfer(peripheral_design.Bus bus, long address, boolean write, long value, int strobe) {
    peripheral_design.Bus.Request request = new peripheral_design.Bus.Request();
    request.select = true;
    request.transfer = 2;
    request.write = write;
    request.address = address;
    if (write && strobe != 15) {
      request.address += Integer.numberOfTrailingZeros(strobe);
      request.size = Integer.bitCount(strobe) == 1 ? 0 : 1;
    }
    check(bus.tick(request, true).ready, "AHB address phase");
    request.select = false;
    request.transfer = 0;
    request.data = value;
    check(!bus.tick(request, true).ready, "AHB target must insert its configured wait");
    peripheral_design.Bus.Output reply = bus.tick(request, true);
    check(reply.ready && !reply.error, "AHB data phase must terminate");
    return reply.data;
  }

  private long read(long offset) {
    return transfer(BASE + offset, false, 0, 15);
  }

  private void write(long offset, long data) {
    transfer(BASE + offset, true, data, 15);
  }

  private void idle(int cycles) {
    for (int i = 0; i < cycles; i++) {
      bus.tick(new peripheral_design.Bus.Request(), true);
    }
  }

  private void certify() {
    write(0, 42);
    write(4, 7);
    long[] expected = {49, 35, 294, 6};
    for (int op = 0; op < expected.length; op++) {
      write(8, op);
      check(read(12) == expected[op], "Arithmetic payload across the bus");
    }
    check(peripheral_design.peripheral_scalar_divider(7.0, 2.0) == 3.5, "Scalar division reference");
  }

  public static void main(String[] args) {
    new peripheral_ahb4_test().certify();
    System.out.println("BFM AHB4 certification passed");
  }
}
