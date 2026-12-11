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
        ADDRESS_BITS = 32;
        DATA_BITS = 32;
        MASK_BITS = 4;
        PUT_FULL_DATA = 0;
        PUT_PARTIAL_DATA = 1;
        GET = 4;
        ACCESS_ACK = 0;
        ACCESS_ACK_DATA = 1;
    end

    properties (SetAccess = private)
        source_width
    end

    properties (Access = private)
        response = []
    end

    methods
        % Initialize the register target and the TileLink UL interface state.
        function obj = peripheral_design(base_addr, timeout, source_width)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                timeout = 32;
            end
            if nargin < 3
                source_width = 4;
            end
            obj.configure(base_addr, timeout);
            validateattributes(source_width, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 16});
            obj.source_width = source_width;
        end

        function out = reset(obj)
            % Drive the bus reset for one cycle.
            out = obj.tick('reset', true);
        end
    end

    methods (Access = private)
        % Validate an A-channel request and keep the D-channel response stable until accepted.
        function o = target_tick(obj, varargin)
            s = obj.inputs(struct('a_valid', false, 'a_opcode', 4, 'a_param', 0, 'a_size', 2, ...
                'a_source', 0, 'a_address', 0, 'a_mask', 15, 'a_data', 0, 'a_corrupt', false, ...
                'd_ready', false, 'reset', false), varargin{:});
            if s.reset
                obj.response = [];
                obj.reset_core();
            end
            o = struct('a_ready', ~s.reset && isempty(obj.response), 'd_valid', ~isempty(obj.response), ...
                'd_opcode', 0, 'd_param', 0, 'd_size', 0, 'd_source', 0, 'd_sink', 0, ...
                'd_denied', false, 'd_data', uint32(0), 'd_corrupt', false);
            if ~isempty(obj.response)
                names = fieldnames(obj.response);
                for k = 1:numel(names)
                    n = names{k};
                    o.(n) = obj.response.(n);
                end
            end
            if s.reset
                return;
            end
            if o.d_valid && s.d_ready
                obj.response = [];
            end
            if s.a_valid && o.a_ready
                d = uint32(0);
                denied = false;
                get = s.a_opcode == obj.GET;
                try
                    m = obj.lanes(s.a_address, s.a_size);
                    obj.byte_mask(s.a_mask);
                    assert(s.a_param == 0 && ~s.a_corrupt && s.a_source >= 0 && ...
                        s.a_source<2^obj.source_width && s.a_source == floor(s.a_source), ...
                        'BFM:Access', 'Invalid TileLink request');
                    if any(s.a_opcode == [obj.GET obj.PUT_FULL_DATA])
                        assert(s.a_mask == m, 'BFM:Access', 'Invalid full-transfer mask');
                    elseif s.a_opcode == obj.PUT_PARTIAL_DATA
                        assert(bitand(uint32(s.a_mask), bitcmp(m)) == 0, 'BFM:Access', 'Partial mask outside transfer lanes');
                    else
                        error('BFM:Access', 'Unsupported TL-UL opcode');
                    end
                    if get
                        d = obj.read_word(s.a_address, m);
                    else
                        obj.write_word(s.a_address, s.a_data, s.a_mask);
                    end
                catch exc
                    if ~obj.is_bus_error(exc)
                        rethrow(exc);
                    end
                    denied = true;
                end
                % Hold D payload until the receiver accepts it.
                obj.response = struct('d_opcode', double(get), 'd_size', s.a_size, 'd_source', s.a_source, ...
                    'd_denied', denied, 'd_data', d, 'd_corrupt', denied && get);
            end
        end
    end

    methods (Access = private)
        function word = transfer(obj, addr, code, mask, data)
            % Hold the A request until accepted, then verify the matching D response.
            opcode = obj.PUT_FULL_DATA;
            response = obj.ACCESS_ACK;
            if isempty(data)
                opcode = obj.GET;
                response = obj.ACCESS_ACK_DATA;
                data = 0;
            end
            for k = 1:obj.timeout
                out = obj.tick('a_valid', true, 'a_address', addr, 'a_size', code, ...
                    'a_mask', mask, 'a_opcode', opcode, 'a_data', data, 'a_source', 0);
                if out.a_ready
                    break;
                end
            end
            assert(out.a_ready, 'BFM:Timeout', 'TileLink A request timed out');
            for k = 1:obj.timeout
                out = obj.tick('d_ready', true);
                if out.d_valid
                    assert(~out.d_denied && ~out.d_corrupt && out.d_source == 0 && ...
                        out.d_opcode == response && out.d_size == code, 'BFM:Access', 'Unexpected TileLink D response');
                    word = out.d_data;
                    return;
                end
            end
            error('BFM:Timeout', 'TileLink D response timed out');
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
