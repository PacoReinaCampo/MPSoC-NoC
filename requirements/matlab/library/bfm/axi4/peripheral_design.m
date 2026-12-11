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

classdef peripheral_design < handle
    % Cycle-based bus functional model patterned on the UART core adapter.
    % Use read, write, or tick to drive the bus. The default target has eight
    % little-endian 32-bit registers at base_addr. Bind a callable taking a signal
    % structure and returning a response structure to drive a different target.
    % Each call to tick advances one clock. A callback must handle omitted idle inputs.

    properties (SetAccess = private)
        base_addr
        timeout
        cycle = 0
    end

    properties (Access = private)
        registers = zeros(1, 8, 'uint32')
        driver = []
    end

    methods
        function bind(obj, driver)
            % Bind an external clock callback, or restore the local register target.
            if nargin < 2
                driver = [];
            end
            assert(isempty(driver) || isa(driver, 'function_handle'), ...
                'BFM:Config', 'The bus callback must be a function handle');
            obj.driver = driver;
        end

        function out = tick(obj, varargin)
            % Drive a cycle and return the target outputs sampled before its edge.
            obj.cycle = obj.cycle + 1;
            if isempty(obj.driver)
                out = obj.target_tick(varargin{:});
            elseif numel(varargin) == 1 && isstruct(varargin{1})
                out = obj.driver(varargin{1});
            else
                out = obj.driver(struct(varargin{:}));
            end
        end

        function value = read(obj, offset, size)
            % Read an unsigned value of 1, 2, or 4 bytes at a byte offset.
            if nargin < 3
                size = 4;
            end
            [addr, code, mask, shift] = obj.transfer_fields(offset, size);
            word = obj.transfer(addr, code, mask, []);
            value = bitand(bitshift(uint32(word), -shift), uint32(2^(8 * size) - 1));
        end

        function write(obj, offset, data, size)
            % Place an unshifted value on the byte lanes selected by its address.
            if nargin < 4
                size = 4;
            end
            [addr, code, mask, shift] = obj.transfer_fields(offset, size);
            validateattributes(data, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 0, '<', 2^(8 * size)});
            obj.transfer(addr, code, mask, bitshift(uint32(data), shift));
        end
    end

    methods (Access = private)
        function configure(obj, base_addr, timeout)
            validateattributes(base_addr, {'numeric'}, ...
                {'scalar', 'real', 'finite', 'integer', '>=', 0, '<=', 4294967264});
            assert(mod(base_addr, 4) == 0, 'BFM:Config', 'Base address must be word aligned');
            validateattributes(timeout, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 1});
            obj.base_addr = double(base_addr);
            obj.timeout = double(timeout);
        end

        function [addr, code, mask, shift] = transfer_fields(obj, offset, size)
            validateattributes(offset, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 0});
            assert(isscalar(size) && any(size == [1 2 4]), 'BFM:Access', 'Unsupported transfer size');
            addr = obj.base_addr + double(offset);
            code = log2(size);
            mask = obj.lanes(addr, code);
            shift = 8 * mod(addr, 4);
        end

        function reset_core(obj)
            obj.registers(:) = uint32(0);
        end

        function index = decode(obj, address)
            address = double(address);
            assert(isscalar(address) && isfinite(address) && address == floor(address) && ...
                address >= obj.base_addr && address < obj.base_addr + 32, ...
                'BFM:Decode', 'Unmapped register address');
            index = 1 + floor((address - obj.base_addr) / 4);
        end

        function value = read_word(obj, address, lanes)
            if nargin < 3
                lanes = 15;
            end
            value = bitand(obj.registers(obj.decode(address)), obj.byte_mask(lanes));
        end

        function write_word(obj, address, data, strobe)
            index = obj.decode(address);
            mask = obj.byte_mask(strobe);
            validateattributes(data, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 0, '<=', 4294967295});
            obj.registers(index) = bitor(bitand(obj.registers(index), bitcmp(mask)), bitand(uint32(data), mask));
        end
    end

    properties (Constant)
        AXI_ADDR_WIDTH = 32;
        AXI_DATA_WIDTH = 32;
        AXI_STRB_WIDTH = 4;
        OKAY = 0;
        EXOKAY = 1;
        SLVERR = 2;
        DECERR = 3;
        FIXED = 0;
        INCR = 1;
        WRAP = 2;
    end

    properties (SetAccess = private)
        id_width
    end

    properties (Access = private)
        aw = [];
        ar = [];
        w = [];
        b = [];
        r = [];
    end

    methods
        % Initialize the register target and the AXI4 interface state.
        function obj = peripheral_design(base_addr, timeout, id_width)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                timeout = 32;
            end
            if nargin < 3
                id_width = 4;
            end
            obj.configure(base_addr, timeout);
            validateattributes(id_width, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 16});
            obj.id_width = id_width;
        end

        function out = reset(obj)
            % Drive the bus reset for one cycle.
            out = obj.tick('aresetn', false);
        end
    end

    methods (Access = private)
        % Buffer independent address and data handshakes and hold B and R responses under backpressure.
        function o = target_tick(obj, varargin)
            s = obj.inputs(struct('awvalid', false, 'awaddr', 0, 'awlen', 0, 'awsize', 2, ...
                'awburst', 1, 'awid', 0, 'awlock', 0, 'awcache', 0, 'awprot', 0, 'awqos', 0, 'awregion', 0, ...
                'wvalid', false, 'wdata', 0, 'wstrb', 15, 'wlast', true, 'bready', false, ...
                'arvalid', false, 'araddr', 0, 'arlen', 0, 'arsize', 2, 'arburst', 1, 'arid', 0, 'arlock', 0, ...
                'arcache', 0, 'arprot', 0, 'arqos', 0, 'arregion', 0, 'rready', false, 'aresetn', true), varargin{:});
            if ~s.aresetn
                obj.clear_channels();
                obj.reset_core();
            end
            o = struct('awready', s.aresetn && isempty(obj.aw) && isempty(obj.b), ...
                'wready', s.aresetn && isempty(obj.w) && isempty(obj.b), ...
                'arready', s.aresetn && isempty(obj.ar) && isempty(obj.r), ...
                'bvalid', ~isempty(obj.b), 'bid', 0, 'bresp', obj.OKAY, 'rvalid', ~isempty(obj.r), ...
                'rid', 0, 'rdata', uint32(0), 'rresp', obj.OKAY, 'rlast', false);
            if o.bvalid
                o.bid = obj.b.ident;
                o.bresp = obj.b.resp;
            end
            if o.rvalid
                o.rid = obj.r.ident;
                o.rdata = obj.r.data;
                o.rresp = obj.r.resp;
                o.rlast = obj.r.last;
            end
            if ~s.aresetn
                return;
            end
            if o.bvalid && s.bready
                obj.b = [];
            end
            if o.rvalid && s.rready
                if obj.r.last
                    obj.ar = [];
                end
                obj.r = [];
            end
            if s.awvalid && o.awready
                obj.aw = obj.burst(s.awaddr, s.awlen, s.awsize, s.awburst, s.awid, s.awlock);
            end
            if s.arvalid && o.arready
                obj.ar = obj.burst(s.araddr, s.arlen, s.arsize, s.arburst, s.arid, s.arlock);
            end
            if s.wvalid && o.wready
                obj.w = struct('data', s.wdata, 'strobe', s.wstrb, 'last', logical(s.wlast));
            end
            % Buffer W independently so write data may precede its address.
            if ~isempty(obj.aw) && ~isempty(obj.w)
                t = obj.aw;
                w = obj.w;
                expected = t.index == t.count;
                if w.last ~= expected
                    t.resp = max(t.resp, obj.SLVERR);
                elseif ~isempty(t.addresses)
                    a = t.addresses(t.index);
                    try
                        obj.byte_mask(w.strobe);
                        assert(bitand(uint32(w.strobe), bitcmp(obj.lanes(a, t.size))) == 0, ...
                            'BFM:Access', 'Strobe outside transfer lanes');
                        obj.write_word(a, w.data, w.strobe);
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        t.resp = max(t.resp, obj.error_response(exc));
                    end
                end
                obj.w = [];
                t.index = t.index+1;
                obj.aw = t;
                if expected || w.last
                    obj.b = struct('ident', t.ident, 'resp', t.resp);
                    obj.aw = [];
                end
            elseif ~isempty(obj.ar) && isempty(obj.r)
                t = obj.ar;
                d = uint32(0);
                resp = t.resp;
                if ~isempty(t.addresses)
                    a = t.addresses(t.index);
                    try
                        d = obj.read_word(a, obj.lanes(a, t.size));
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        resp = obj.error_response(exc);
                    end
                end
                obj.r = struct('ident', t.ident, 'data', d, 'resp', resp, 'last', t.index == t.count);
                t.index = t.index+1;
                obj.ar = t;
            end
        end
    end

    methods (Access = private)
        % Discard outstanding AXI4 channel state on reset.
        function clear_channels(obj)
            obj.aw = [];
            obj.ar = [];
            obj.w = [];
            obj.b = [];
            obj.r = [];
        end

        % Validate the burst and compute beat addresses without crossing a 4 KiB boundary.
        function t = burst(obj, address, len, size_code, kind, ident, lock)
            a = double(address);
            n = double(len)+1;
            z = double(size_code);
            count_valid = isscalar(n) && isfinite(n) && n == floor(n) && n >= 1 && n <= 256;
            valid = count_valid && any(z == [0 1 2]) && a >= 0 && a <= 4294967295 && a == floor(a) && ...
                mod(a, 2^z) == 0 && any(kind == [obj.FIXED obj.INCR obj.WRAP]) && ~lock && ...
                (kind ~= obj.FIXED || n <= 16) && (kind ~= obj.WRAP || any(n == [2 4 8 16])) && ...
                ident >= 0 && ident<2^obj.id_width && ident == floor(ident);
            addresses = [];
            if valid
                step = 2^z;
                boundary = floor(a/(n*step))*(n*step);
                if kind == obj.FIXED
                    addresses = repmat(a, 1, n);
                else
                    addresses = a+(0:n-1)*step;
                end
                if kind == obj.WRAP
                    addresses = boundary+mod(addresses-boundary, n*step);
                end
                valid = all(floor(addresses/4096) == floor(a/4096)) && ...
                    all(floor((addresses+step-1)/4096) == floor(a/4096)) && all(addresses+step-1 <= 4294967295);
            end
            resp = obj.OKAY;
            if ~valid
                addresses = [];
                resp = obj.SLVERR;
            end
            t = struct('addresses', addresses, 'count', max(1, min(n, 256)), 'index', 1, 'size', z, 'ident', ident, 'resp', resp);
        end

        % Translate an address decode or register access failure to an AXI4 response.
        function r = error_response(obj, exc)
            r = obj.SLVERR;
            if strcmp(exc.identifier, 'BFM:Decode')
                r = obj.DECERR;
            end
        end
    end

    methods (Access = private)
        function word = transfer(obj, addr, code, mask, data)
            % Keep AW and W valid independently until their corresponding handshakes.
            if ~isempty(data)
                aw_pending = true;
                w_pending = true;
                for k = 1:obj.timeout
                    out = obj.tick('awvalid', aw_pending, 'awaddr', addr, 'awsize', code, ...
                        'awlen', 0, 'awburst', obj.INCR, 'awid', 0, ...
                        'wvalid', w_pending, 'wdata', data, 'wstrb', mask, 'wlast', true);
                    aw_pending = aw_pending && ~out.awready;
                    w_pending = w_pending && ~out.wready;
                    if ~aw_pending && ~w_pending
                        break;
                    end
                end
                assert(~aw_pending && ~w_pending, 'BFM:Timeout', 'AXI4 write request timed out');
                for k = 1:obj.timeout
                    out = obj.tick('bready', true);
                    if out.bvalid
                        obj.check_response(out.bid == 0, out.bresp);
                        word = uint32(0);
                        return;
                    end
                end
                error('BFM:Timeout', 'AXI4 B response timed out');
            end
            for k = 1:obj.timeout
                out = obj.tick('arvalid', true, 'araddr', addr, 'arsize', code, ...
                    'arlen', 0, 'arburst', obj.INCR, 'arid', 0);
                if out.arready
                    break;
                end
            end
            assert(out.arready, 'BFM:Timeout', 'AXI4 read request timed out');
            for k = 1:obj.timeout
                out = obj.tick('rready', true);
                if out.rvalid
                    obj.check_response(out.rid == 0 && out.rlast, out.rresp);
                    word = out.rdata;
                    return;
                end
            end
            error('BFM:Timeout', 'AXI4 R response timed out');
        end

        function check_response(obj, framing_valid, resp)
            if resp == obj.DECERR
                error('BFM:Decode', 'AXI4 DECERR response');
            end
            assert(framing_valid && resp == obj.OKAY, 'BFM:Access', 'Unexpected AXI4 response');
        end
    end

    methods (Static, Access = private)
        function s = inputs(s, varargin)
            if numel(varargin) == 1 && isstruct(varargin{1})
                t = varargin{1};
                assert(isscalar(t), 'BFM:Input', 'Expected scalar structure');
                names = fieldnames(t);
                for k = 1:numel(names)
                    n = names{k};
                    assert(isfield(s, n), 'BFM:Input', 'Unknown field: %s', n);
                    s.(n) = t.(n);
                end
            else
                assert(mod(numel(varargin), 2) == 0, 'BFM:Input', 'Expected name/value pairs');
                for k = 1:2:numel(varargin)
                    n = char(varargin{k});
                    assert(isfield(s, n), 'BFM:Input', 'Unknown field: %s', n);
                    s.(n) = varargin{k+1};
                end
            end
        end

        function s = lanes(address, size_code)
            a = double(address);
            n = double(size_code);
            assert(isscalar(a) && isfinite(a) && a >= 0 && a <= 4294967295 && a == floor(a) && ...
                isscalar(n) && any(n == [0 1 2]) && mod(a, 2^n) == 0, 'BFM:Access', 'Unsupported size or alignment');
            s = uint32((2^(2^n)-1)*2^mod(a, 4));
        end

        function mask = byte_mask(strobe)
            validateattributes(strobe, {'numeric', 'logical'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative', '<=', 15});
            mask = uint32(0);
            for k = 0:3
                if bitget(uint32(strobe), k+1)
                    mask = bitor(mask, bitshift(uint32(255), 8*k));
                end
            end
        end

        function yes = is_bus_error(exc)
            yes = strncmp(exc.identifier, 'BFM:', 4) || strncmp(exc.identifier, 'MATLAB:expected', 15) || ...
                strncmp(exc.identifier, 'MATLAB:validators:', 18) || strncmp(exc.identifier, 'Octave:invalid-input-arg', 24);
        end

        function n = wait_count(n)
            validateattributes(n, {'numeric'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative'});
            n = double(n);
        end
    end
end
