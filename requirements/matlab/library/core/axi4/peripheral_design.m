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
        % Initialize the NoC mesh and the AXI4 interface state.
        function obj = peripheral_design(base_addr, id_width, mesh_x, mesh_y)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                id_width = 4;
            end
            if nargin < 3
                mesh_x = 2;
            end
            if nargin < 4
                mesh_y = 2;
            end
            obj.configure(base_addr, mesh_x, mesh_y);
            validateattributes(id_width, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 16});
            obj.id_width = id_width;
        end

        % Buffer independent address and data handshakes and hold B and R responses under backpressure.
        function o = tick(obj, varargin)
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
            o.irq = obj.irq_active();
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
                            'NOC:Access', 'Strobe outside transfer lanes');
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
            obj.tick_mesh();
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
            if strcmp(exc.identifier, 'NOC:Decode')
                r = obj.DECERR;
            end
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
