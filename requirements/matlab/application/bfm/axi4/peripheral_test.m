%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Copyright (c) 2020-2024 by the author(s)                                      ##
%%                                                                               ##
%% Permission is hereby granted, free of charge, to any person obtaining a copy  ##
%% of this software and associated documentation files (the "Software"), to deal ##
%% in the Software without restriction, including without limitation the rights  ##
%% to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
%% copies of the Software, and to permit persons to whom the Software is         ##
%% furnished to do so, subject to the following conditions:                      ##
%%                                                                               ##
%% The above copyright notice and this permission notice shall be included in    ##
%% all copies or substantial portions of the Software.                           ##
%%                                                                               ##
%% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
%% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
%% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
%% AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
%% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
%% OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
%% THE SOFTWARE.                                                                 ##
%%                                                                               ##
%% ============================================================================= ##
%% Author(s):                                                                    ##
%%   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
%%                                                                               ##
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Self-test for the AXI4 bus functional model.
% Load the matching library from the repository, independent of the current directory.
test_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(test_dir, '..', '..', '..', 'library', 'bfm', 'axi4'));
bus = peripheral_design(256, 8);
bus.reset();
assert(bus.read(0) == 0);

% Check word transfers, natural byte lanes, halfwords, and neighboring registers.
bus.write(0, hex2dec('12345678'));
bus.write(4, hex2dec('DEADBEEF'));
bus.write(1, hex2dec('AB'), 1);
bus.write(2, hex2dec('CDEF'), 2);
assert(bus.read(0) == hex2dec('CDEFAB78'));
assert(bus.read(1, 1) == hex2dec('AB'));
assert(bus.read(2, 2) == hex2dec('CDEF'));
assert(bus.read(4) == hex2dec('DEADBEEF'));

% Reject misalignment before driving the bus.
cycle = bus.cycle;
try
    bus.read(1, 2);
    error('BFM:Test', 'Misaligned read was accepted');
catch exc
    assert(strcmp(exc.identifier, 'BFM:Access'));
end
assert(bus.cycle == cycle);

% The local target reports an unmapped bus access.
try
    bus.read(32);
    error('BFM:Test', 'Unmapped read was accepted');
catch exc
    assert(strcmp(exc.identifier, 'BFM:Decode'));
end

% Exercise a two-beat read burst and stable payload while RREADY is low.
out = bus.tick('arvalid', true, 'araddr', bus.base_addr, 'arlen', 1);
assert(out.arready);
first = bus.tick();
assert(first.rvalid && ~first.rlast && first.rdata == hex2dec('CDEFAB78'));
assert(isequal(bus.tick(), first));
assert(isequal(bus.tick('rready', true), first));
last = bus.tick('rready', true);
assert(last.rvalid && last.rlast && last.rdata == hex2dec('DEADBEEF'));

% A stalled external target reaches the configured timeout.
bus.bind(@(~) struct('arready', false));
try
    bus.read(0);
    error('BFM:Test', 'A stalled read did not time out');
catch exc
    assert(strcmp(exc.identifier, 'BFM:Timeout'));
end
bus.bind();

bus.reset();
assert(bus.read(0) == 0 && bus.read(4) == 0);
fprintf('AXI4 BFM tests passed.\n');
