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

package lifecycle.bfm.tl

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

// Bus transactions advance the DUT only at the protocol's handshake edges.
final class BusTransactions(dut: PeripheralDesign, port: Int = 0) {
  private val bus = dut.io.bus(port)
  private val base = BigInt(0)

  def initialize(): Unit = {
    bus.a_valid.poke(false.B)
    bus.a_opcode.poke(0.U)
    bus.a_param.poke(0.U)
    bus.a_size.poke(0.U)
    bus.a_source.poke(0.U)
    bus.a_address.poke(0.U)
    bus.a_mask.poke(0.U)
    bus.a_data.poke(0.U)
    bus.a_corrupt.poke(false.B)
    bus.d_ready.poke(false.B)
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
    bus.a_valid.poke(true.B)
    bus.a_opcode.poke((if (!writing) 4 else if (lanes == 15) 0 else 1).U)
    bus.a_address.poke(address.U)
    bus.a_size.poke(2.U)
    bus.a_mask.poke(lanes.U)
    bus.a_data.poke(value.U)
    bus.a_source.poke(1.U)
    await(bus.a_ready)
    dut.clock.step()
    bus.a_valid.poke(false.B)
    await(bus.d_valid)
    bus.d_denied.expect(false.B)
    bus.d_source.expect(1.U)
    bus.d_opcode.expect((if (writing) 0 else 1).U)
    val result = bus.d_data.peek().litValue
    bus.d_ready.poke(true.B)
    dut.clock.step()
    bus.d_ready.poke(false.B)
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

    host.write(0, 42)
    host.write(4, 7)
    for ((expected, opcode) <- Seq(49, 35, 294, 6).zipWithIndex) {
      host.write(8, opcode)
      assert(host.read(12) == expected)
    }
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The BFM TL peripheral" should "complete its reference transactions" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
