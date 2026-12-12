// Copyright (c) 2022-2023 by the author(s)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
// Author(s):
// Paco Reina Campo <pacoreinacampo@queenfield.tech>

package lifecycle.noc.ahb4

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

// Bus transactions advance the DUT only at the protocol's handshake edges.
final class BusTransactions(dut: PeripheralDesign, port: Int = 0) {
  private val bus = dut.io.bus(port)
  private val base = BigInt(0)

  def initialize(): Unit = {
    bus.hsel.poke(false.B)
    bus.haddr.poke(0.U)
    bus.htrans.poke(0.U)
    bus.hwrite.poke(false.B)
    bus.hsize.poke(0.U)
    bus.hburst.poke(0.U)
    bus.hprot.poke(0.U)
    bus.hmastlock.poke(false.B)
    bus.hwdata.poke(0.U)
    bus.hready.poke(false.B)
  }

  def read(offset: Int): BigInt = transfer(base + offset, 0, false, 15)

  def write(offset: Int, value: BigInt, lanes: Int = 15): Unit = {
    transfer(base + offset, value, true, lanes)
    ()
  }

  private def await(signal: Bool): Unit = {
    var elapsed = 0
    while (!signal.peek().litToBoolean && elapsed < 64) {
      dut.clock.step()
      elapsed += 1
    }
    signal.expect(true.B)
  }

  private def transfer(address: BigInt, value: BigInt, writing: Boolean, lanes: Int): BigInt = {
    val byteOffset = if (lanes == 15) 0 else Integer.numberOfTrailingZeros(lanes)
    val size = if (lanes == 15) 2 else if (Integer.bitCount(lanes) == 2) 1 else 0
    bus.hready.poke(true.B)
    bus.hsel.poke(true.B)
    bus.htrans.poke(2.U)
    bus.haddr.poke((address + byteOffset).U)
    bus.hsize.poke(size.U)
    bus.hwrite.poke(writing.B)
    dut.clock.step()
    bus.hsel.poke(false.B)
    bus.htrans.poke(0.U)
    bus.hwdata.poke(value.U)
    await(bus.hreadyout)
    bus.hresp.expect(false.B)
    val result = bus.hrdata.peek().litValue
    dut.clock.step()
    result
  }

}

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    val host = new BusTransactions(dut)
    (0 until 1).foreach(port => new BusTransactions(dut, port).initialize())

    dut.io.busReset.poke(true.B)
    dut.clock.step(2)
    dut.io.busReset.poke(false.B)

    assert(host.read(28) == 0x20200)
    host.write(32 * 3 + 24, 1)
    host.write(4, 3)
    host.write(0, BigInt("12345678", 16))
    host.write(8, 1)
    dut.clock.step(8)
    dut.io.irq.expect(true.B)
    assert(host.read(32 * 3 + 16) == 0)
    assert(host.read(32 * 3 + 12) == BigInt("12345678", 16))
    dut.io.irq.expect(false.B)
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The NOC AHB4 peripheral" should "complete its reference transactions" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
