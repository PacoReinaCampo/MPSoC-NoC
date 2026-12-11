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
        PADDR_WIDTH = 32;
        PDATA_WIDTH = 32;
        PSTRB_WIDTH = 4;
        PPROT_WIDTH = 3;
    end

    properties (SetAccess = private)
        wait_states
    end

    properties (Access = private)
        pending = []
    end

    methods
        % Initialize the register target and the APB4 interface state.
        function obj = peripheral_design(base_addr, timeout, wait_states)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                timeout = 32;
            end
            if nargin < 3
                wait_states = 0;
            end
            obj.configure(base_addr, timeout);
            obj.wait_states = obj.wait_count(wait_states);
        end

        function out = reset(obj)
            % Drive the bus reset for one cycle.
            out = obj.tick('presetn', false);
        end
    end

    methods (Access = private)
        % Latch SETUP controls and complete the register access in ACCESS after any configured wait states.
        function out = target_tick(obj, varargin)
            s = obj.inputs(struct('psel', false, 'penable', false, 'paddr', 0, 'pwrite', false, ...
                'pwdata', 0, 'pstrb', 0, 'pprot', 0, 'presetn', true), varargin{:});
            if ~s.presetn
                obj.pending = [];
                obj.reset_core();
            end
            out = struct('pready', false, 'prdata', uint32(0), 'pslverr', false);
            if ~s.presetn
                return;
            end
            request = [double(s.paddr) double(s.pwrite) double(s.pwdata) double(s.pstrb) double(s.pprot)];
            if ~s.psel
                obj.pending = [];
            elseif ~s.penable
                % Capture setup phase; complete only in an access phase.
                obj.pending = struct('request', request, 'wait', obj.wait_states);
            elseif ~isempty(obj.pending)
                if obj.pending.wait > 0
                    obj.pending.wait = obj.pending.wait-1;
                else
                    out.pready = true;
                    try
                        assert(isequal(request, obj.pending.request), 'BFM:Access', 'APB controls changed');
                        obj.lanes(s.paddr, 2);
                        if s.pwrite
                            obj.write_word(s.paddr, s.pwdata, s.pstrb);
                        else
                            assert(s.pstrb == 0, 'BFM:Access', 'PSTRB must be zero for reads');
                            out.prdata = obj.read_word(s.paddr);
                        end
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        out.pslverr = true;
                    end
                    obj.pending = [];
                end
            else
                out.pready = true;
                out.pslverr = true;
            end
        end
    end

    methods (Access = private)
        function word = transfer(obj, addr, ~, mask, data)
            % The APB address selects a word. PSTRB selects the bytes of a write.
            write = ~isempty(data);
            if ~write
                data = 0;
            end
            setup = struct('psel', true, 'paddr', 4 * floor(addr / 4), ...
                'pwrite', write, 'pwdata', data, 'pstrb', double(write) * double(mask));
            obj.tick(setup);
            setup.penable = true;
            for k = 1:obj.timeout
                out = obj.tick(setup);
                if out.pready
                    assert(~out.pslverr, 'BFM:Access', 'APB4 PSLVERR response');
                    word = out.prdata;
                    return;
                end
            end
            error('BFM:Timeout', 'APB4 access phase timed out');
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
