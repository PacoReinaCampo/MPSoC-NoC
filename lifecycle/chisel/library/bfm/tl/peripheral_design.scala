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

class BusPort(val idWidth: Int = 4) extends Bundle {
  val a_valid = Input(Bool())
  val a_opcode = Input(UInt(3.W))
  val a_param = Input(UInt(3.W))
  val a_size = Input(UInt(3.W))
  val a_source = Input(UInt(idWidth.W))
  val a_address = Input(UInt(32.W))
  val a_mask = Input(UInt(4.W))
  val a_data = Input(UInt(32.W))
  val a_corrupt = Input(Bool())
  val d_ready = Input(Bool())
  val a_ready = Output(Bool())
  val d_valid = Output(Bool())
  val d_opcode = Output(UInt(3.W))
  val d_param = Output(UInt(2.W))
  val d_size = Output(UInt(3.W))
  val d_source = Output(UInt(idWidth.W))
  val d_sink = Output(UInt(1.W))
  val d_denied = Output(Bool())
  val d_data = Output(UInt(32.W))
  val d_corrupt = Output(Bool())
}

// A single protocol endpoint. Chisel reset clears pending bus transactions.
class BusAdapter(idWidth: Int = 4) extends Module {
  require(idWidth >= 1 && idWidth <= 16)
  val io = IO(new Bundle {
    val bus = new BusPort(idWidth)
    val register = new RegisterAccess
  })
  // Validate an A beat and hold the D payload unchanged until D is accepted.
  val pending = RegInit(false.B)
  val savedOpcode = RegInit(0.U(3.W))
  val savedSize = RegInit(0.U(3.W))
  val savedSource = RegInit(0.U(idWidth.W))
  val savedData = RegInit(0.U(32.W))
  val denied = RegInit(false.B)
  val read = io.bus.a_opcode === 4.U
  val full = io.bus.a_opcode === 0.U
  val partial = io.bus.a_opcode === 1.U
  val lanes = ByteLanes.select(io.bus.a_address, io.bus.a_size)
  val valid = ByteLanes.aligned(io.bus.a_address, io.bus.a_size) && !io.bus.a_corrupt &&
    io.bus.a_param === 0.U && ((read || full) && io.bus.a_mask === lanes ||
      partial && (io.bus.a_mask & ~lanes) === 0.U)
  val accept = io.bus.a_valid && io.bus.a_ready

  io.register.active := accept && valid
  io.register.commit := io.register.active && io.register.response === 0.U
  io.register.write := !read
  io.register.address := io.bus.a_address
  io.register.data := io.bus.a_data
  io.register.lanes := io.bus.a_mask
  io.bus.a_ready := !pending && !reset.asBool
  io.bus.d_valid := pending && !reset.asBool
  io.bus.d_opcode := Mux(pending, savedOpcode, 0.U)
  io.bus.d_size := Mux(pending, savedSize, 0.U)
  io.bus.d_source := Mux(pending, savedSource, 0.U)
  io.bus.d_data := Mux(pending, savedData, 0.U)
  io.bus.d_denied := pending && denied
  io.bus.d_corrupt := pending && denied && savedOpcode === 1.U
  io.bus.d_param := 0.U
  io.bus.d_sink := 0.U

  when(io.bus.d_ready && io.bus.d_valid) { pending := false.B }
  when(accept) {
    val failed = !valid || io.register.response =/= 0.U
    pending := true.B
    savedOpcode := read.asUInt
    savedSize := io.bus.a_size
    savedSource := io.bus.a_source
    savedData := Mux(read && !failed, io.register.readData, 0.U)
    denied := failed
  }
}

// Bus reset clears protocol and peripheral state. RAM contents survive bus reset.
class PeripheralDesign(baseAddress: BigInt = 0, idWidth: Int = 4) extends Module {
  require(baseAddress >= 0 && baseAddress % 4 == 0 && baseAddress < BigInt("4294967296"))
  val io = IO(new Bundle {
    val busReset = Input(Bool())
    val bus = Vec(1, new BusPort(idWidth))

  })

  val activeReset = reset.asBool || io.busReset
  val adapters = Seq.fill(1)(withReset(activeReset) { Module(new BusAdapter(idWidth)) })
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
