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

/** BFM functional model for the BB certification. */
public final class peripheral_design extends RegisterWindow {
  public peripheral_design() {
    this(0);
  }

  private long first, second;
  private int operation;

  public peripheral_design(long baseAddress) {
    super(baseAddress, 16);
  }

  // Retain the scalar arithmetic operations used by the Python reference.
  public static double peripheral_scalar_adder(double first, double second) {
    return first + second;
  }

  public static double peripheral_scalar_subtractor(double first, double second) {
    return first - second;
  }

  public static double peripheral_scalar_multiplier(double first, double second) {
    return first * second;
  }

  public static double peripheral_scalar_divider(double first, double second) {
    return first / second;
  }

  @Override
  public void reset() {
    first = second = operation = 0;
  }

  @Override
  protected boolean validRead(long offset, int lanes) {
    return offset != 12 || operation != 3 || second != 0;
  }

  @Override
  protected long readRegister(long offset, boolean consume) {
    switch ((int) offset) {
      case 0: return first;
      case 4: return second;
      case 8: return operation;
      case 12:
        switch (operation) {
          case 0: return first + second;
          case 1: return first - second;
          case 2: return first * second;
          default: return second == 0 ? 0 : first / second;
        }
      default: throw new AssertionError(offset);
    }
  }

  @Override
  protected boolean writeRegister(long offset, long data, long mask, boolean commit) {
    if (offset == 12) {
      return false;
    }
    if (commit) {
      switch ((int) offset) {
        case 0: first = merge(first, data, mask); break;
        case 4: second = merge(second, data, mask); break;
        case 8: operation = (int) merge(operation, data, mask) & 3; break;
        default: throw new AssertionError(offset);
      }
    }
    return true;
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
    return false;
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
