// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////

#ifndef MPSOC_NOC_TL_PERIPHERAL_DESIGN_HPP
#define MPSOC_NOC_TL_PERIPHERAL_DESIGN_HPP
#include <cstddef>
#include <cstdint>
#include <memory>

namespace mpsoc
{
namespace noc
{
namespace tl
{

enum Status {
    PERIPHERAL_OK = 0,
    PERIPHERAL_ACCESS_ERROR = 2,
    PERIPHERAL_DECODE_ERROR = 3,
    PERIPHERAL_TIMEOUT = 4
};

/* Options supplied when allocating an independent model instance. */
struct Config {
    std::uint32_t base_addr{};
    unsigned wait_states{}, id_width{}, timeout{};
    bool word_addressed{};
    unsigned mesh_x{}, mesh_y{};
};

/* A 32-byte register bank per mesh tile, in row-major order. */
enum Register {
    NOC_TILE_STRIDE = 32,
    NOC_TX_DATA = 0,
    NOC_TX_DEST = 4,
    NOC_COMMAND = 8,
    NOC_RX_DATA = 12,
    NOC_RX_SOURCE = 16,
    NOC_STATUS = 20,
    NOC_IRQ_ENABLE = 24,
    NOC_NODE_INFO = 28
};

/* TileLink UL A opcodes are 0 (PutFullData), 1 (PutPartialData) and 4 (Get). */
struct Input {
    bool reset{}, a_valid{}, a_corrupt{}, d_ready{};
    std::uint32_t a_address{}, a_data{};
    unsigned a_opcode{4}, a_param{}, a_size{2}, a_source{}, a_mask{15};
};
struct Output {
    bool a_ready{}, d_valid{}, d_denied{}, d_corrupt{};
    std::uint32_t d_data{};
    unsigned d_opcode{}, d_param{}, d_size{}, d_source{}, d_sink{};

    bool irq{};
};

namespace detail
{
struct ModelState;
}

/* An independently owned peripheral and its TL bus state. */
class PeripheralDesign
{
  public:
    static Config defaults() noexcept;

    // Allocate the model and reject invalid configuration with std::invalid_argument.
    explicit PeripheralDesign(const Config &config = defaults());
    ~PeripheralDesign();

    // Sample bus and peripheral outputs, then advance one clock.
    Output tick(const Input &input = Input{});

    // Drive a blocking 1-, 2- or 4-byte transfer with right-justified data.
    // Call while the bus is idle. A failed read leaves value unchanged.
    Status transfer(bool write, std::uint32_t offset, unsigned bytes, std::uint32_t &value);

    // Inspect a word by absolute byte address without side effects or a clock edge.
    Status peek(std::uint32_t address, std::uint32_t &value) const;
    std::uint64_t cycle() const noexcept;

  private:
    std::unique_ptr<detail::ModelState> state_;
};

} // namespace tl
} // namespace noc
} // namespace mpsoc

#endif // MPSOC_NOC_TL_PERIPHERAL_DESIGN_HPP
