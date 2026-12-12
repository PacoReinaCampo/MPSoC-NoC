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

package lifecycle.bfm.axi4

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
  val awvalid = Input(Bool())
  val awaddr = Input(UInt(32.W))
  val awlen = Input(UInt(8.W))
  val awsize = Input(UInt(3.W))
  val awburst = Input(UInt(2.W))
  val awid = Input(UInt(idWidth.W))
  val awlock = Input(Bool())
  val wvalid = Input(Bool())
  val wdata = Input(UInt(32.W))
  val wstrb = Input(UInt(4.W))
  val wlast = Input(Bool())
  val bready = Input(Bool())
  val arvalid = Input(Bool())
  val araddr = Input(UInt(32.W))
  val arlen = Input(UInt(8.W))
  val arsize = Input(UInt(3.W))
  val arburst = Input(UInt(2.W))
  val arid = Input(UInt(idWidth.W))
  val arlock = Input(Bool())
  val rready = Input(Bool())
  val awready = Output(Bool())
  val wready = Output(Bool())
  val bvalid = Output(Bool())
  val bresp = Output(UInt(2.W))
  val bid = Output(UInt(idWidth.W))
  val arready = Output(Bool())
  val rvalid = Output(Bool())
  val rdata = Output(UInt(32.W))
  val rresp = Output(UInt(2.W))
  val rid = Output(UInt(idWidth.W))
  val rlast = Output(Bool())
}

// A single protocol endpoint. Chisel reset clears pending bus transactions.
class BusAdapter(idWidth: Int = 4) extends Module {
  require(idWidth >= 1 && idWidth <= 16)
  val io = IO(new Bundle {
    val bus = new BusPort(idWidth)
    val register = new RegisterAccess
  })
  // Store one descriptor per direction and an independent W beat.
  class Descriptor extends Bundle {
    val address = UInt(32.W)
    val remaining = UInt(8.W)
    val size = UInt(3.W)
    val burst = UInt(2.W)
    val id = UInt(idWidth.W)
    val wrapMask = UInt(32.W)
    val invalid = Bool()
  }

  def initialize(desc: Descriptor, address: UInt, length: UInt, size: UInt,
      burst: UInt, id: UInt, locked: Bool): Unit = {
    val count = length +& 1.U
    val span = (count << size)
    val wrapLength = length === 1.U || length === 3.U || length === 7.U || length === 15.U
    val extent = Mux(burst === 0.U, 1.U << size, span)
    val end = address +& extent - 1.U

    desc.address := address
    desc.remaining := length
    desc.size := size
    desc.burst := burst
    desc.id := id
    desc.wrapMask := span - 1.U
    desc.invalid := !ByteLanes.aligned(address, size) || locked || burst === 3.U ||
      (burst === 0.U && length > 15.U) || (burst === 2.U && !wrapLength) ||
      (burst =/= 2.U && end(end.getWidth - 1, 12) =/= address(31, 12))
  }

  def advance(desc: Descriptor): Unit = {
    val incremented = desc.address + (1.U << desc.size)
    val wrapped = (desc.address & ~desc.wrapMask) | (incremented & desc.wrapMask)
    desc.address := MuxLookup(desc.burst, incremented)(Seq(0.U -> desc.address, 2.U -> wrapped))
    desc.remaining := desc.remaining - 1.U
  }

  val aw = Reg(new Descriptor)
  val ar = Reg(new Descriptor)
  val hasAw = RegInit(false.B)
  val hasAr = RegInit(false.B)
  val hasW = RegInit(false.B)
  val wData = Reg(UInt(32.W))
  val wMask = Reg(UInt(4.W))
  val wLast = Reg(Bool())
  val hasB = RegInit(false.B)
  val bCode = RegInit(0.U(2.W))
  val hasR = RegInit(false.B)
  val rCode = Reg(UInt(2.W))
  val rData = Reg(UInt(32.W))
  val rLast = Reg(Bool())
  val enabled = !reset.asBool

  io.bus.awready := enabled && !hasAw && !hasB
  io.bus.arready := enabled && !hasAr && !hasR
  io.bus.wready := enabled && !hasW && !hasB
  io.bus.bvalid := enabled && hasB
  io.bus.bid := Mux(hasB, aw.id, 0.U)
  io.bus.bresp := Mux(hasB, bCode, 0.U)
  io.bus.rvalid := enabled && hasR
  io.bus.rid := Mux(hasR, ar.id, 0.U)
  io.bus.rresp := Mux(hasR, rCode, 0.U)
  io.bus.rdata := Mux(hasR, rData, 0.U)
  io.bus.rlast := hasR && rLast

  when(io.bus.awvalid && io.bus.awready) {
    initialize(aw, io.bus.awaddr, io.bus.awlen, io.bus.awsize, io.bus.awburst, io.bus.awid, io.bus.awlock)
    hasAw := true.B
    bCode := 0.U
  }
  when(io.bus.arvalid && io.bus.arready) {
    initialize(ar, io.bus.araddr, io.bus.arlen, io.bus.arsize, io.bus.arburst, io.bus.arid, io.bus.arlock)
    hasAr := true.B
  }
  when(io.bus.wvalid && io.bus.wready) {
    hasW := true.B
    wData := io.bus.wdata
    wMask := io.bus.wstrb
    wLast := io.bus.wlast
  }
  when(io.bus.bvalid && io.bus.bready) { hasB := false.B }
  when(io.bus.rvalid && io.bus.rready) {
    hasR := false.B
    when(rLast) { hasAr := false.B }
  }

  // Share the peripheral port. A write beat wins when both directions are ready.
  val writeBeat = enabled && hasAw && hasW
  val readBeat = enabled && hasAr && !hasR && !writeBeat
  val address = Mux(writeBeat, aw.address, ar.address)
  val size = Mux(writeBeat, aw.size, ar.size)
  val lanes = ByteLanes.select(address, size)
  val badWrite = aw.invalid || (wMask & ~lanes) =/= 0.U || wLast =/= (aw.remaining === 0.U)
  val malformed = Mux(writeBeat, badWrite, ar.invalid)

  io.register.active := (writeBeat || readBeat) && !malformed
  io.register.commit := io.register.active && io.register.response === 0.U
  io.register.address := address
  io.register.write := writeBeat
  io.register.data := wData
  io.register.lanes := Mux(writeBeat, wMask, lanes)
  val code = Mux(malformed, 2.U, io.register.response)

  when(writeBeat) {
    hasW := false.B
    bCode := Mux(code > bCode, code, bCode)
    when(aw.remaining === 0.U || wLast) {
      hasAw := false.B
      hasB := true.B
    }.otherwise {
      advance(aw)
    }
  }
  when(readBeat) {
    hasR := true.B
    rCode := code
    rData := Mux(code === 0.U, io.register.readData, 0.U)
    rLast := ar.remaining === 0.U
    when(ar.remaining =/= 0.U) { advance(ar) }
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
