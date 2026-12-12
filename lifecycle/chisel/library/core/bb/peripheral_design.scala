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

package lifecycle.noc.bb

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
  val per_en = Input(Bool())
  val per_addr = Input(UInt(14.W))
  val per_din = Input(UInt(16.W))
  val per_we = Input(UInt(2.W))
  val per_dout = Output(UInt(16.W))
}

// A single protocol endpoint. Chisel reset clears pending bus transactions.
class BusAdapter(baseAddress: BigInt, nodes: Int) extends Module {
  val io = IO(new Bundle {
    val bus = new BusPort()
    val register = new RegisterAccess
  })
  // BackBone addresses 16-bit words. Preserve the upper half of a split read.
  val address = Cat(io.bus.per_addr, 0.U(1.W))
  val upper = io.bus.per_addr(0)
  val writing = io.bus.per_we.orR
  val saved = RegInit(false.B)
  val savedAddress = Reg(UInt(13.W))
  val savedHigh = Reg(UInt(16.W))
  val hit = saved && upper && io.bus.per_addr(13, 1) === savedAddress

  io.register.active := io.bus.per_en && !reset.asBool && (writing || !hit)
  io.register.commit := io.register.active && io.register.response === 0.U
  io.register.address := address
  io.register.write := writing
  io.register.data := Mux(upper, Cat(io.bus.per_din, 0.U(16.W)), io.bus.per_din)
  io.register.lanes := Mux(writing, Mux(upper, Cat(io.bus.per_we, 0.U(2.W)), io.bus.per_we), 15.U)
  io.bus.per_dout := 0.U
  when(io.bus.per_en && !writing && !reset.asBool) {
    when(hit) {
      io.bus.per_dout := savedHigh
    }.elsewhen(io.register.response === 0.U) {
      io.bus.per_dout := Mux(upper, io.register.readData(31, 16), io.register.readData(15, 0))
    }
  }
  when(io.bus.per_en && !reset.asBool) {
    saved := !writing && !upper && io.register.response === 0.U
    when(!writing && !upper) {
      savedAddress := io.bus.per_addr(13, 1)
      savedHigh := io.register.readData(31, 16)
    }
  }

  // A DATA read consumes an entry on the low half only. Keep its high half for later reads.
  val latchedData = RegInit(VecInit(Seq.fill(nodes)(0.U(16.W))))
  when(io.bus.per_en && !writing && !reset.asBool) {
    when(address >= baseAddress.U && address < baseAddress.U + (nodes * 32).U && (address - baseAddress.U)(4, 0) === 14.U) {
      io.register.active := false.B
      io.bus.per_dout := (if (nodes == 1) latchedData(0) else latchedData(((address - baseAddress.U) >> 5)(math.max(1, log2Ceil(nodes)) - 1, 0)))
    }.elsewhen(address >= baseAddress.U && address < baseAddress.U + (nodes * 32).U && (address - baseAddress.U)(4, 0) === 12.U && io.register.response === 0.U) {
      (if (nodes == 1) latchedData(0) else latchedData(((address - baseAddress.U) >> 5)(math.max(1, log2Ceil(nodes)) - 1, 0))) := io.register.readData(31, 16)
    }
  }
}

// Bus reset clears protocol and peripheral state. RAM contents survive bus reset.
class PeripheralDesign(baseAddress: BigInt = 384, meshX: Int = 2, meshY: Int = 2) extends Module {
  require(baseAddress >= 0 && baseAddress % 4 == 0 && baseAddress < BigInt("32768"))
  val io = IO(new Bundle {
    val busReset = Input(Bool())
    val bus = Vec(1, new BusPort())
    val irq = Output(Bool())
  })

  val activeReset = reset.asBool || io.busReset
  val adapters = Seq.fill(1)(withReset(activeReset) { Module(new BusAdapter(baseAddress, meshX * meshY)) })
  for (port <- 0 until 1) {
    adapters(port).io.bus <> io.bus(port)
  }

  withReset(activeReset) {
    require(meshX >= 1 && meshX <= 16 && meshY >= 1 && meshY <= 16)
    val nodes = meshX * meshY
    val nodeWidth = math.max(1, log2Ceil(nodes))
    class Packet extends Bundle {
      val source = UInt(nodeWidth.W)
      val destination = UInt(nodeWidth.W)
      val data = UInt(32.W)
    }
    val inputValid = RegInit(VecInit(Seq.fill(nodes)(VecInit(Seq.fill(5)(false.B)))))
    val inputs = Reg(Vec(nodes, Vec(5, new Packet)))
    val mailValid = RegInit(VecInit(Seq.fill(nodes)(false.B)))
    val mail = Reg(Vec(nodes, new Packet))
    val txData = RegInit(VecInit(Seq.fill(nodes)(0.U(32.W))))
    val txDest = RegInit(VecInit(Seq.fill(nodes)(0.U(nodeWidth.W))))
    val irqEnable = RegInit(VecInit(Seq.fill(nodes)(false.B)))
    val rotation = RegInit(VecInit(Seq.fill(nodes)(0.U(3.W))))
    val inject = WireDefault(false.B)
    val consume = WireDefault(false.B)
    val selectedTile = WireDefault(0.U(nodeWidth.W))

    io.irq := (0 until nodes).map(tile => mailValid(tile) && irqEnable(tile)).reduce(_ || _)

    // Route along X before Y. Each source may advance only one hop on an edge.
    for (tile <- 0 until nodes) {
      val candidates = Wire(Vec(5, new Packet))
      candidates := inputs(tile)
      val available = Wire(Vec(5, Bool()))
      available := inputValid(tile)
      when(inject && selectedTile === tile.U) {
        candidates(0).source := tile.U
        candidates(0).destination := txDest(tile)
        candidates(0).data := txData(tile)
        available(0) := true.B
        inputs(tile)(0) := candidates(0)
        inputValid(tile)(0) := true.B
      }
      when(consume && selectedTile === tile.U) { mailValid(tile) := false.B }

      val eligible = Wire(Vec(5, Bool()))
      val direction = Wire(Vec(5, UInt(3.W)))
      val neighbors = Seq(tile, if (tile % meshX < meshX - 1) tile + 1 else tile,
        if (tile % meshX > 0) tile - 1 else tile,
        if (tile / meshX < meshY - 1) tile + meshX else tile,
        if (tile / meshX > 0) tile - meshX else tile)
      for (port <- 0 until 5) {
        val destination = candidates(port).destination
        val x = destination % meshX.U
        direction(port) := Mux(x > (tile % meshX).U, 1.U,
          Mux(x < (tile % meshX).U, 2.U, Mux(destination > tile.U, 3.U,
            Mux(destination < tile.U, 4.U, 0.U))))
        val space = VecInit(Seq(!mailValid(tile) || consume && selectedTile === tile.U) ++
          (1 until 5).map(dir => !inputValid(neighbors(dir))(dir)))
        eligible(port) := available(port) && space(direction(port))
      }

      val order = VecInit((0 until 5).map { slot =>
        val sum = rotation(tile) +& slot.U
        Mux(sum >= 5.U, sum - 5.U, sum)(2, 0)
      })
      val orderedEligible = VecInit((0 until 5).map(slot => eligible(order(slot))))
      val grant = order(PriorityEncoder(orderedEligible.asUInt))
      when(orderedEligible.asUInt.orR) {
        val packet = candidates(grant)
        val path = direction(grant)
        inputValid(tile)(grant) := false.B
        rotation(tile) := Mux(grant === 4.U, 0.U, grant + 1.U)
        when(path === 0.U) {
          mail(tile) := packet
          mailValid(tile) := true.B
        }
        for (dir <- 1 until 5 if neighbors(dir) != tile) {
          when(path === dir.U) {
            val next = neighbors(dir)
            inputs(next)(dir) := packet
            inputValid(next)(dir) := true.B
          }
        }
      }
    }

    for (port <- (0 until 1).reverse) {
      val access = adapters(port).io.register
      val address = access.address
      val offset = (address - baseAddress.U(32.W)) & "hfffffffc".U
      val mask = ByteLanes.mask(access.lanes)
      val maskedData = access.data & mask
      val write = access.commit && access.write && mask.orR
      def merge(value: UInt): UInt = (value.pad(32) & ~mask) | maskedData
      def outside(window: BigInt): Bool = {
        require(baseAddress + window <= BigInt("32768"))
        address < baseAddress.U || offset >= window.U
      }

      val tile = (offset >> 5)(nodeWidth - 1, 0)
      val register = offset(4, 0)
      selectedTile := tile
      val destination = merge(txDest(tile))
      val launch = register === 8.U && maskedData(0)
      val invalid = MuxLookup(register, true.B)(Seq(
        0.U -> false.B, 4.U -> (destination >= nodes.U),
        8.U -> (launch && inputValid(tile)(0)), 24.U -> false.B
      ))
      val value = MuxLookup(register, 0.U(32.W))(Seq(
        0.U -> txData(tile), 4.U -> txDest(tile),
        12.U -> Mux(mailValid(tile), mail(tile).data, 0.U),
        16.U -> Mux(mailValid(tile), mail(tile).source, 0.U),
        20.U -> Cat(mailValid(tile), !inputValid(tile)(0)),
        24.U -> irqEnable(tile).asUInt,
        28.U -> (tile | ((meshX << 8) | (meshY << 16)).U)
      ))
      access.readData := value & mask
      access.response := Mux(outside(BigInt(nodes) * 32), 3.U,
        Mux(access.write && mask.orR && invalid, 2.U, 0.U))
      inject := write && launch
      consume := access.commit && !access.write && mask.orR && register === 12.U

      when(write) {
        switch(register) {
          is(0.U) { txData(tile) := merge(txData(tile)) }
          is(4.U) { txDest(tile) := destination(nodeWidth - 1, 0) }
          is(24.U) { when(mask(0)) { irqEnable(tile) := access.data(0) } }
        }
      }
    }
  }
}
