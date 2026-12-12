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

package lifecycle.bfm.wb

import chisel3._
import chisel3.util._

// Normalize each bus beat into a byte-masked access to the peripheral.
class RegisterAccess extends Bundle {
  val active = Output(Bool())
  val commit = Output(Bool())
  val write = Output(Bool())
  val address = Output(UInt(32.W))
  val data = Output(UInt(32.W))
  val lanes = Output(UInt(4.W))
  val readData = Input(UInt(32.W))
  val response = Input(UInt(2.W))
}

object ByteLanes {
  def mask(lanes: UInt): UInt = Cat((3 to 0 by -1).map(lane => Fill(8, lanes(lane))))

  def aligned(address: UInt, size: UInt): Bool =
    size === 0.U || (size === 1.U && !address(0)) ||
      (size === 2.U && address(1, 0) === 0.U)

  def select(address: UInt, size: UInt): UInt = {
    val lanes = MuxLookup(size, 0.U(4.W))(Seq(0.U -> 1.U, 1.U -> 3.U, 2.U -> 15.U))
    (lanes << address(1, 0))(3, 0)
  }
}

class BusPort() extends Bundle {
  val cyc_i = Input(Bool())
  val stb_i = Input(Bool())
  val we_i = Input(Bool())
  val adr_i = Input(UInt(32.W))
  val dat_i = Input(UInt(32.W))
  val sel_i = Input(UInt(4.W))
  val ack_o = Output(Bool())
  val err_o = Output(Bool())
  val dat_o = Output(UInt(32.W))
}

// A single protocol endpoint. Chisel reset clears pending bus transactions.
class BusAdapter(waitStates: Int = 0, wordAddressed: Boolean = false) extends Module {
  require(waitStates >= 0)
  val io = IO(new Bundle {
    val bus = new BusPort()
    val register = new RegisterAccess
  })
  // Terminate a Classic bus cycle after the configured wait and validate held controls.
  val request = io.bus.cyc_i && io.bus.stb_i && !reset.asBool
  val controls = Cat(io.bus.adr_i, io.bus.we_i, io.bus.dat_i, io.bus.sel_i)
  val captured = Reg(UInt(69.W))
  val waitCount = RegInit(0.U(math.max(1, log2Ceil(waitStates + 1)).W))
  val address = if (wordAddressed) Cat(io.bus.adr_i, 0.U(2.W)) else io.bus.adr_i
  val finish = request && waitCount === waitStates.U
  val stable = if (waitStates == 0) true.B else controls === captured
  val valid = stable && ByteLanes.aligned(address, 2.U) && address <= "hffffffff".U

  when(!request || finish) {
    waitCount := 0.U
  }.otherwise {
    when(waitCount === 0.U) { captured := controls }
    waitCount := waitCount + 1.U
  }

  io.register.active := finish && valid
  io.register.commit := io.register.active && io.register.response === 0.U
  io.register.write := io.bus.we_i
  io.register.address := address
  io.register.data := io.bus.dat_i
  io.register.lanes := io.bus.sel_i
  io.bus.ack_o := finish && valid && io.register.response === 0.U
  io.bus.err_o := finish && !io.bus.ack_o
  io.bus.dat_o := Mux(io.bus.ack_o && !io.bus.we_i, io.register.readData, 0.U)
}

// Bus reset clears protocol and peripheral state. RAM contents survive bus reset.
class PeripheralDesign(baseAddress: BigInt = 0, waitStates: Int = 0, wordAddressed: Boolean = false) extends Module {
  require(baseAddress >= 0 && baseAddress % 4 == 0 && baseAddress < BigInt("4294967296"))
  val io = IO(new Bundle {
    val busReset = Input(Bool())
    val bus = Vec(1, new BusPort())

  })

  val activeReset = reset.asBool || io.busReset
  val adapters = Seq.fill(1)(withReset(activeReset) { Module(new BusAdapter(waitStates, wordAddressed)) })
  for (port <- 0 until 1) {
    adapters(port).io.bus <> io.bus(port)
  }

  withReset(activeReset) {
    val operands = RegInit(VecInit(Seq.fill(2)(0.U(32.W))))
    val operation = RegInit(0.U(2.W))

    for (port <- (0 until 1).reverse) {
      val access = adapters(port).io.register
      val address = access.address
      val offset = (address - baseAddress.U(32.W)) & "hfffffffc".U
      val mask = ByteLanes.mask(access.lanes)
      val maskedData = access.data & mask
      val write = access.commit && access.write && mask.orR
      def merge(value: UInt): UInt = (value.pad(32) & ~mask) | maskedData
      def outside(window: BigInt): Bool = {
        require(baseAddress + window <= BigInt("4294967296"))
        address < baseAddress.U || offset >= window.U
      }

      // The arithmetic payload gives the bus model deterministic stimulus and responses.
      // Division returns an unsigned integer quotient; zero divisors produce an access error.
      val result = MuxLookup(operation, 0.U(32.W))(Seq(
        0.U -> (operands(0) + operands(1)),
        1.U -> (operands(0) - operands(1)),
        2.U -> (operands(0) * operands(1))(31, 0),
        3.U -> Mux(operands(1) === 0.U, 0.U, operands(0) / operands(1))
      ))
      val abort = offset === 12.U && (access.write || (operation === 3.U && operands(1) === 0.U))
      val value = MuxLookup(offset, 0.U(32.W))(Seq(
        0.U -> operands(0), 4.U -> operands(1), 8.U -> operation, 12.U -> result
      ))

      access.response := Mux(outside(16), 3.U, Mux(abort, 2.U, 0.U))
      access.readData := value & mask
      when(write) {
        switch(offset) {
          is(0.U) { operands(0) := merge(operands(0)) }
          is(4.U) { operands(1) := merge(operands(1)) }
          is(8.U) { operation := merge(operation)(1, 0) }
        }
      }
    }
  }
}
