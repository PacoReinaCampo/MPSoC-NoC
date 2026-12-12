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

use core_library_apb4::code::peripheral_design::*;

fn main() {
    let mut invalid = Config::default();
    invalid.base_addr |= 1;
    assert!(Model::new(invalid).is_err());

    let config = Config::default();
    let mut model = Model::new(config).expect("valid configuration");

    let mut idle = Input::default();
    let mut value: u32;
    assert_eq!(model.cycle(), 0);
    idle.reset = true;
    model.tick(idle);
    idle.reset = false;
    assert_eq!(model.cycle(), 1);
    let tile: u32 = 3 * NOC_TILE_STRIDE;
    value = 0x50607080;
    assert_eq!(model.write(NOC_TX_DATA, 4, value), STATUS_OK);
    value = 3;
    assert_eq!(model.write(NOC_TX_DEST, 4, value), STATUS_OK);
    value = 1;
    assert_eq!(model.write(tile + NOC_IRQ_ENABLE, 4, value), STATUS_OK);
    assert_eq!(model.write(NOC_COMMAND, 4, value), STATUS_OK);
    for _ in 0..4 {
        model.tick(idle);
    }
    assert!(model.tick(idle).irq);
    assert_eq!(read_into(&mut model, tile + NOC_RX_SOURCE, 4, &mut value), STATUS_OK);
    assert_eq!(value, 0);
    assert_eq!(read_into(&mut model, tile + NOC_RX_DATA, 4, &mut value), STATUS_OK);
    assert_eq!(value, 0x50607080);
    assert!(!model.tick(idle).irq);
    println!("NoC / APB4 passed");
}

fn read_into(model: &mut Model, offset: u32, bytes: u32, value: &mut u32) -> Status {
    let (data, status) = model.read(offset, bytes);
    if status == STATUS_OK {
        *value = data;
    }
    status
}
