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
    % Cycle-based NoC with the same XY mesh and register map as the HDL model.
    % Tick returns the pre-edge bus and interrupt outputs, then advances the mesh.
    % Accepted MMIO accesses take effect before routing for that clock edge.

    properties (Constant)
        % Each tile holds a 32-byte window. Write TX_DATA and TX_DEST, then COMMAND bit 0.
        % STATUS bits 0 and 1 report TX readiness and RX validity.
        % Read RX_SOURCE before RX_DATA, which releases the one-entry mailbox.
        TILE_STRIDE = 32;
        TX_DATA = 0;
        TX_DEST = 4;
        COMMAND = 8;
        RX_DATA = 12;
        RX_SOURCE = 16;
        STATUS = 20;
        IRQ_ENABLE = 24;
        NODE_INFO = 28;
    end

    properties (Constant, Access = private)
        LOCAL = 1;
        EAST = 2;
        WEST = 3;
        NORTH = 4;
        SOUTH = 5;
        PORT_COUNT = 5;
    end

    properties (SetAccess = private)
        base_addr
        mesh_x
        mesh_y
        node_count
    end

    properties (Access = private)
        window_size
        input_valid
        packet_source
        packet_destination
        packet_data
        rx_valid
        rx_data
        rx_source
        tx_data
        tx_dest
        irq_enable
        grant_start
    end

    methods (Access = private)
        function configure(obj, base_addr, mesh_x, mesh_y)
            validateattributes(mesh_x, {'numeric'}, {'scalar','integer','>=',1,'<=',16});
            validateattributes(mesh_y, {'numeric'}, {'scalar','integer','>=',1,'<=',16});
            obj.mesh_x = double(mesh_x);
            obj.mesh_y = double(mesh_y);
            obj.node_count = obj.mesh_x * obj.mesh_y;
            obj.window_size = obj.node_count * obj.TILE_STRIDE;
            validateattributes(base_addr, {'numeric'}, {'scalar','integer','nonnegative', ...
                '<=',2^32 - obj.window_size});
            assert(mod(base_addr, 4) == 0, 'NOC:Config', 'Base address must be word aligned');
            obj.base_addr = double(base_addr);
            obj.reset_core();
        end

        function reset_core(obj)
            n = obj.node_count;
            obj.input_valid = false(n, obj.PORT_COUNT);
            obj.packet_source = zeros(n, obj.PORT_COUNT);
            obj.packet_destination = zeros(n, obj.PORT_COUNT);
            obj.packet_data = zeros(n, obj.PORT_COUNT, 'uint32');
            obj.rx_valid = false(1,n);
            obj.rx_data = zeros(1,n,'uint32');
            obj.rx_source = zeros(1,n);
            obj.tx_data = zeros(1,n,'uint32');
            obj.tx_dest = zeros(1,n);
            obj.irq_enable = false(1,n);
            obj.grant_start = repmat(obj.LOCAL,1,n);
        end

        function active = irq_active(obj)
            % An enabled receive mailbox asserts IRQ until the packet is consumed.
            active = any(obj.irq_enable & obj.rx_valid);
        end

        function [tile,offset] = decode(obj, address)
            address = double(address);
            assert(isscalar(address) && isfinite(address) && address == floor(address) && ...
                address >= obj.base_addr && address < obj.base_addr + obj.window_size, ...
                'NOC:Decode', 'Unmapped tile register address');
            delta = address - obj.base_addr;
            tile = floor(delta / obj.TILE_STRIDE) + 1;
            offset = 4 * floor(mod(delta, obj.TILE_STRIDE) / 4);
        end

        function data = peek(obj, tile, offset)
            % Observe registers without consuming a receive mailbox.
            switch offset
                case obj.TX_DATA
                    data = obj.tx_data(tile);
                case obj.TX_DEST
                    data = uint32(obj.tx_dest(tile));
                case obj.RX_DATA
                    data = uint32(0);
                    if obj.rx_valid(tile)
                        data = obj.rx_data(tile);
                    end
                case obj.RX_SOURCE
                    data = uint32(obj.rx_source(tile));
                case obj.STATUS
                    data = uint32(~obj.input_valid(tile,obj.LOCAL) + 2 * obj.rx_valid(tile));
                case obj.IRQ_ENABLE
                    data = uint32(obj.irq_enable(tile));
                case obj.NODE_INFO
                    data = uint32(tile - 1 + 256 * obj.mesh_x + 65536 * obj.mesh_y);
                otherwise
                    data = uint32(0);
            end
        end

        function data = read_word(obj, address, lanes, commit)
            if nargin < 3
                lanes = 15;
            end
            if nargin < 4
                commit = true;
            end
            [tile,offset] = obj.decode(address);
            data = bitand(obj.peek(tile, offset), obj.byte_mask(lanes));
            if commit && lanes ~= 0 && offset == obj.RX_DATA
                obj.rx_valid(tile) = false;
            end
        end

        function write_word(obj, address, data, strobe, commit)
            if nargin < 4
                strobe = 15;
            end
            if nargin < 5
                commit = true;
            end
            [tile,offset] = obj.decode(address);
            mask = obj.byte_mask(strobe);
            validateattributes(data, {'numeric'}, {'scalar','real','finite','integer','>=',0,'<=',4294967295});
            if strobe == 0
                return;
            end
            value = bitor(bitand(obj.peek(tile, offset), bitcmp(mask)), bitand(uint32(data), mask));
            switch offset
                case obj.TX_DATA
                    if commit
                        obj.tx_data(tile) = value;
                    end
                case obj.TX_DEST
                    assert(value < obj.node_count, 'NOC:Access', 'Destination tile is outside the mesh');
                    if commit
                        obj.tx_dest(tile) = double(value);
                    end
                case obj.COMMAND
                    if bitget(value, 1)
                        assert(~obj.input_valid(tile, obj.LOCAL), 'NOC:Access', 'The local injection slot is busy');
                        if commit
                            obj.input_valid(tile, obj.LOCAL) = true;
                            obj.packet_source(tile, obj.LOCAL) = tile - 1;
                            obj.packet_destination(tile, obj.LOCAL) = obj.tx_dest(tile);
                            obj.packet_data(tile, obj.LOCAL) = obj.tx_data(tile);
                        end
                    end
                case obj.IRQ_ENABLE
                    if commit
                        obj.irq_enable(tile) = logical(bitget(value, 1));
                    end
                otherwise
                    error('NOC:Access', 'Read-only tile register');
            end
        end

        function [direction,neighbor] = route(obj, tile, destination)
            % Protocol tile IDs are zero-based. Matrix rows are one-based.
            x = mod(tile - 1, obj.mesh_x);
            target_x = mod(destination, obj.mesh_x);
            if target_x > x
                direction = obj.EAST;
                neighbor = tile + 1;
            elseif target_x < x
                direction = obj.WEST;
                neighbor = tile - 1;
            elseif destination > tile - 1
                direction = obj.NORTH;
                neighbor = tile + obj.mesh_x;
            elseif destination < tile - 1
                direction = obj.SOUTH;
                neighbor = tile - obj.mesh_x;
            else
                direction = obj.LOCAL;
                neighbor = tile;
            end
        end

        function tick_mesh(obj)
            % Observe the mesh after MMIO and before routing. Each flit moves at most one hop.
            valid = obj.input_valid;
            sources = obj.packet_source;
            destinations = obj.packet_destination;
            payloads = obj.packet_data;
            mailbox_full = obj.rx_valid;
            for tile = 1:obj.node_count
                for offset = 0:obj.PORT_COUNT-1
                    port = mod(obj.grant_start(tile) - 1 + offset, obj.PORT_COUNT) + 1;
                    if ~valid(tile, port)
                        continue;
                    end
                    [direction,neighbor] = obj.route(tile, destinations(tile, port));
                    if direction == obj.LOCAL
                        if mailbox_full(tile)
                            continue;
                        end
                        obj.rx_valid(tile) = true;
                        obj.rx_source(tile) = sources(tile,port);
                        obj.rx_data(tile) = payloads(tile,port);
                    else
                        % A directional input has exactly one upstream writer.
                        if valid(neighbor,direction)
                            continue;
                        end
                        obj.input_valid(neighbor,direction) = true;
                        obj.packet_source(neighbor,direction) = sources(tile,port);
                        obj.packet_destination(neighbor,direction) = destinations(tile,port);
                        obj.packet_data(neighbor,direction) = payloads(tile,port);
                    end
                    obj.input_valid(tile,port) = false;
                    obj.grant_start(tile) = mod(port, obj.PORT_COUNT) + 1;
                    break;
                end
            end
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
        % Initialize the NoC mesh and the TileLink UL interface state.
        function obj = peripheral_design(base_addr, source_width, mesh_x, mesh_y)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                source_width = 4;
            end
            if nargin < 3
                mesh_x = 2;
            end
            if nargin < 4
                mesh_y = 2;
            end
            obj.configure(base_addr, mesh_x, mesh_y);
            validateattributes(source_width, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 16});
            obj.source_width = source_width;
        end

        % Validate an A-channel request and keep the D-channel response stable until accepted.
        function o = tick(obj, varargin)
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
            o.irq = obj.irq_active();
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
                        'NOC:Access', 'Invalid TileLink request');
                    if any(s.a_opcode == [obj.GET obj.PUT_FULL_DATA])
                        assert(s.a_mask == m, 'NOC:Access', 'Invalid full-transfer mask');
                    elseif s.a_opcode == obj.PUT_PARTIAL_DATA
                        assert(bitand(uint32(s.a_mask), bitcmp(m)) == 0, 'NOC:Access', 'Partial mask outside transfer lanes');
                    else
                        error('NOC:Access', 'Unsupported TL-UL opcode');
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
            obj.tick_mesh();
        end
    end

    methods (Static, Access = private)
        function s = inputs(s, varargin)
            if numel(varargin) == 1 && isstruct(varargin{1})
                t = varargin{1};
                assert(isscalar(t), 'NOC:Input', 'Expected scalar structure');
                names = fieldnames(t);
                for k = 1:numel(names)
                    n = names{k};
                    assert(isfield(s, n), 'NOC:Input', 'Unknown field: %s', n);
                    s.(n) = t.(n);
                end
            else
                assert(mod(numel(varargin), 2) == 0, 'NOC:Input', 'Expected name/value pairs');
                for k = 1:2:numel(varargin)
                    n = char(varargin{k});
                    assert(isfield(s, n), 'NOC:Input', 'Unknown field: %s', n);
                    s.(n) = varargin{k+1};
                end
            end
        end

        function s = lanes(address, size_code)
            a = double(address);
            n = double(size_code);
            assert(isscalar(a) && isfinite(a) && a >= 0 && a <= 4294967295 && a == floor(a) && ...
                isscalar(n) && any(n == [0 1 2]) && mod(a, 2^n) == 0, 'NOC:Access', 'Unsupported size or alignment');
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
            yes = strncmp(exc.identifier, 'NOC:', 4) || strncmp(exc.identifier, 'MATLAB:expected', 15) || ...
                strncmp(exc.identifier, 'MATLAB:validators:', 18) || strncmp(exc.identifier, 'Octave:invalid-input-arg', 24);
        end

        function n = wait_count(n)
            validateattributes(n, {'numeric'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative'});
            n = double(n);
        end
    end
end
