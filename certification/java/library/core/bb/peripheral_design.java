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

package bb;

import java.util.Arrays;

/** NOC functional model for the BB certification. */
public final class peripheral_design extends RegisterWindow {
  public peripheral_design() {
    this(384, 2, 2);
  }

  private static final class Packet {
    final int source, destination;
    final long data;

    Packet(int source, int destination, long data) {
      this.source = source;
      this.destination = destination;
      this.data = data;
    }
  }

  private static final class Tile {
    final Packet[] inputs = new Packet[5];
    int destination, source, priority;
    long data;
    Packet received;
    boolean interruptEnable;
  }

  private final int width, height;
  private final Tile[] nodes;

  public peripheral_design(long baseAddress, int width, int height) {
    super(baseAddress, (long) width * height * 32);
    if (width < 1 || width > 16 || height < 1 || height > 16) {
      throw new IllegalArgumentException("Invalid mesh dimensions");
    }
    this.width = width;
    this.height = height;
    nodes = new Tile[width * height];
    reset();
  }

  @Override
  public void reset() {
    Arrays.setAll(nodes, unused -> new Tile());
  }

  public boolean irq() {
    return Arrays.stream(nodes).anyMatch(node -> node.interruptEnable && node.received != null);
  }

  @Override
  public void advance() {
    // Each router grants one eligible input. A flit travels at most one hop per clock.
    Packet[][] snapshot = Arrays.stream(nodes).map(node -> node.inputs.clone()).toArray(Packet[][]::new);
    boolean[] occupied = new boolean[nodes.length];
    for (int tile = 0; tile < nodes.length; tile++) {
      occupied[tile] = nodes[tile].received != null;
    }
    for (int tile = 0; tile < nodes.length; tile++) {
      Tile node = nodes[tile];
      for (int step = 0; step < 5; step++) {
        int port = (node.priority + step) % 5;
        Packet packet = snapshot[tile][port];
        if (packet == null) {
          continue;
        }
        int x = tile % width;
        int destinationX = packet.destination % width;
        int direction = 0;
        int neighbor = tile;
        if (destinationX > x) {
          direction = 1;
          neighbor++;
        } else if (destinationX < x) {
          direction = 2;
          neighbor--;
        } else if (packet.destination > tile) {
          direction = 3;
          neighbor += width;
        } else if (packet.destination < tile) {
          direction = 4;
          neighbor -= width;
        }
        if (direction == 0) {
          if (occupied[tile]) {
            continue;
          }
          node.received = packet;
          node.source = packet.source;
        } else {
          if (snapshot[neighbor][direction] != null) {
            continue;
          }
          nodes[neighbor].inputs[direction] = packet;
        }
        node.inputs[port] = null;
        node.priority = (port + 1) % 5;
        break;
      }
    }
  }

  @Override
  protected long readRegister(long offset, boolean consume) {
    int tile = (int) (offset >>> 5);
    Tile node = nodes[tile];
    switch ((int) offset & 31) {
      case 0: return node.data;
      case 4: return node.destination;
      case 8: return 0;
      case 12:
        long payload = node.received == null ? 0 : node.received.data;
        if (consume) {
          node.received = null;
        }
        return payload;
      case 16: return node.source;
      case 20: return (node.inputs[0] == null ? 1 : 0) | (node.received != null ? 2 : 0);
      case 24: return node.interruptEnable ? 1 : 0;
      case 28: return tile | (width << 8) | (height << 16);
      default: throw new AssertionError(offset);
    }
  }

  @Override
  protected boolean writeRegister(long offset, long data, long mask, boolean commit) {
    int tile = (int) (offset >>> 5);
    Tile node = nodes[tile];
    long value = merge(readRegister(offset, false), data, mask);
    switch ((int) offset & 31) {
      case 0: if (commit) { node.data = value; } return true;
      case 4:
        if (value >= nodes.length) { return false; }
        if (commit) { node.destination = (int) value; }
        return true;
      case 8:
        if ((value & 1) == 0) { return true; }
        if (node.inputs[0] != null) { return false; }
        if (commit) { node.inputs[0] = new Packet(tile, node.destination, node.data); }
        return true;
      case 24: if (commit) { node.interruptEnable = (value & 1) != 0; } return true;
      default: return false;
    }
  }
}

abstract class RegisterWindow {
  public static final int OKAY = 0;
  public static final int SLVERR = 2;
  public static final int DECERR = 3;
  protected static final long WORD = 0xffff_ffffL;
  protected final long baseAddress;
  private final long windowBytes;

  protected RegisterWindow(long baseAddress, long windowBytes) {
    if (baseAddress < 0 || (baseAddress & 3) != 0 ||
        windowBytes < 4 || windowBytes > 0x1_0000_0000L - baseAddress) {
      throw new IllegalArgumentException("Invalid register window");
    }
    if (baseAddress + windowBytes > 32768) {
      throw new IllegalArgumentException("BackBone window exceeds its address space");
    }
    this.baseAddress = baseAddress;
    this.windowBytes = windowBytes;
  }

  public static final class Response {
    public final long data;
    public final int code;

    Response(long data, int code) {
      this.data = data & WORD;
      this.code = code;
    }
  }

  /** Expand the four byte enables in little-endian order. */
  protected static long byteMask(int lanes) {
    long mask = 0;
    for (int lane = 0; lane < 4; lane++) {
      if ((lanes & (1 << lane)) != 0) {
        mask |= 0xffL << (8 * lane);
      }
    }
    return mask;
  }

  protected static long merge(long oldValue, long data, long mask) {
    return (oldValue & ~mask) | (data & mask);
  }

  protected static int lanes(long address, int size) {
    if (address < 0 || address > WORD || size < 0 || size > 2 ||
        (address & ((1 << size) - 1)) != 0) {
      return 0;
    }
    return ((1 << (1 << size)) - 1) << (address & 3);
  }

  protected boolean mapped(long offset) {
    return true;
  }

  protected boolean validRead(long offset, int lanes) {
    return true;
  }

  protected abstract long readRegister(long offset, boolean consume);
  protected abstract boolean writeRegister(long offset, long data, long mask, boolean commit);
  public abstract void reset();
  public void advance() {}

  /** Inspect or commit an access. Preview can never consume or update peripheral state. */
  public final Response access(long address, boolean write, long data, int strobe, boolean commit) {
    long offset = (address - baseAddress) & ~3L;
    if (address < baseAddress || address >= baseAddress + windowBytes || !mapped(offset)) {
      return new Response(0, DECERR);
    }
    if (strobe < 0 || strobe > 15 || write && (data & ~WORD) != 0) {
      return new Response(0, SLVERR);
    }
    long mask = byteMask(strobe);
    if (!write) {
      if (!validRead(offset, strobe)) {
        return new Response(0, SLVERR);
      }
      return new Response(mask == 0 ? 0 : readRegister(offset, commit) & mask, OKAY);
    }
    return new Response(0, mask == 0 || writeRegister(offset, data, mask, commit) ? OKAY : SLVERR);
  }

  public final long inspect(long offset) {
    Response response = access(baseAddress + offset, false, 0, 15, false);
    if (response.code != OKAY) {
      throw new IllegalArgumentException("Unmapped register");
    }
    return response.data;
  }

  private static boolean isPacketData(long offset) {
    return false;
  }

  private static boolean hasReadSideEffect(long offset) {
    return offset >= 0 && offset % 32 == 12;
  }

  /** BackBone transfers halfwords across two byte lanes and uses a word address. */
  public static final class Bus {
    private final RegisterWindow core;
    private long readAddress = -1, writeAddress = -1;
    private long readHigh, writeLow;
    private final java.util.Map<Long, Long> dataHigh = new java.util.HashMap<>();

    public static final class Output {
      public final int data;
      public final int code;

      Output(long data, int code) {
        this.data = (int) data & 0xffff;
        this.code = code;
      }
    }

    public Bus(RegisterWindow core) {
      this.core = core;
    }

    public Output tick(boolean enable, int address, int data, int strobe, boolean reset) {
      if (reset) {
        readAddress = writeAddress = -1;
        dataHigh.clear();
        core.reset();
        return new Output(0, OKAY);
      }
      core.advance();
      if (!enable) {
        return new Output(0, OKAY);
      }
      if (address < 0 || address >= 16384 || data < 0 || data > 65535 || strobe < 0 || strobe > 3) {
        return new Output(0, SLVERR);
      }
      long aligned = (address & ~1L) << 1;
      boolean high = (address & 1) != 0;
      boolean packet = isPacketData(aligned - core.baseAddress);
      if (strobe != 0) {
        readAddress = -1;
        if (packet) {
          long previousAddress = writeAddress;
          writeAddress = -1;
          if (strobe != 3) {
            return new Output(0, SLVERR);
          }
          if (!high) {
            writeAddress = aligned;
            writeLow = data;
            return new Output(0, OKAY);
          }
          if (previousAddress != aligned) {
            return new Output(0, SLVERR);
          }
          return new Output(0, core.access(aligned, true, (long) data << 16 | writeLow, 15, true).code);
        }
        return new Output(0, core.access(aligned, true, (long) data << (high ? 16 : 0),
            strobe << (high ? 2 : 0), true).code);
      }
      if (high && readAddress == aligned) {
        readAddress = -1;
        return new Output(readHigh, OKAY);
      }
      boolean destructive = hasReadSideEffect(aligned - core.baseAddress);
      if (high && destructive) {
        return new Output(packet ? 0 : dataHigh.getOrDefault(aligned, 0L), packet ? SLVERR : OKAY);
      }
      Response result = core.access(aligned, false, 0, 15, !high);
      if (!high && result.code == OKAY) {
        if (destructive && !packet) {
          dataHigh.put(aligned, result.data >>> 16);
        } else {
          readAddress = aligned;
          readHigh = result.data >>> 16;
        }
      }
      return new Output(result.data >>> (high ? 16 : 0), result.code);
    }
  }
}
