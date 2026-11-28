//! Source-only types and values. No native identity or authorization is minted.
const std = @import("std");
const f = @import("transit_sql_frontend");
const s = @import("Syntax.zig");
const Graph = @import("Graph.zig");
pub const Scalar = struct {
    base: s.ScalarType,
    domain: ?Graph.Ref = null,
    numeric: ?s.NumericType = null,
    pub fn eql(left: Scalar, right: Scalar) bool {
        return left.base == right.base and std.meta.eql(left.numeric, right.numeric) and std.meta.eql(left.domain, right.domain);
    }
    pub fn label(self: Scalar, graph: Graph) []const u8 {
        if (self.domain) |ref| return graph.getDefinition(ref).domain.?.identity;
        return switch (self.base) {
            .bigint => "BIGINT",
            .text => "TEXT",
            .boolean => "BOOLEAN",
            .uuid => "UUID",
            .timestamptz => "TIMESTAMPTZ",
            .date => "DATE",
            .json => "JSON",
            .interval => "INTERVAL",
            .numeric => "NUMERIC",
            .binary => "BINARY",
        };
    }
    pub fn physical(self: Scalar) f.Types.Type {
        return switch (self.base) {
            .bigint => .int64,
            .text => .utf8,
            .boolean => .boolean,
            .uuid => .uuid,
            .timestamptz => .{ .timestamp = .utc },
            .date => .date,
            .json => .json,
            .interval => .interval,
            .numeric => .{ .decimal = self.numeric.? },
            .binary => .binary,
        };
    }
    pub fn hash(self: Scalar, graph: Graph, into: *std.crypto.hash.sha2.Sha256) void {
        Graph.hashPart(into, @tagName(self.base));
        if (self.numeric) |d| into.update(&.{ d.precision, d.scale });
        if (self.domain) |ref| {
            Graph.hashPart(into, "domain");
            Graph.hashPart(into, graph.getDefinition(ref).domain.?.identity);
        } else Graph.hashPart(into, "scalar");
    }
};
pub const Numeric = struct { coefficient: i128, type: s.NumericType };
pub const Primitive = union(enum) { integer: i64, text: []const u8, boolean: bool, uuid: []const u8, timestamptz: []const u8, date: []const u8, json: []const u8, interval: s.Interval, numeric: Numeric, binary: []const u8 };
pub const FieldDomain = struct { name: []const u8, domain: ?Graph.Ref = null, fields: []const FieldDomain = &.{} };
pub const SchemaBinding = struct { logical: []const u8, concrete: []const u8 };
pub const ReferenceTable = struct { table: *const Table, columns: []const []const u8 };
pub const ResourceKind = enum { table, stream, queue, view };
pub const Table = struct {
    schema_name: []const u8 = "public",
    name: []const u8,
    schema: f.TableSchema.Schema,
    domains: []const ?Graph.Ref,
    nested_domains: []const []const FieldDomain = &.{},
    owner: usize,
    encapsulated: bool = false,
    kind: ResourceKind = .table,
    view_digest: ?[32]u8 = null,
    log: ?f.LogDdl.Configured = null,
    /// Preserve the frozen default-policy identity while distinguishing the
    /// admitted Queue lease overrides using bound (millisecond) values.
    pub fn hashLogPolicy(self: Table, into: *std.crypto.hash.sha2.Sha256) void {
        const log = self.log orelse return;
        if (self.kind != .queue) return;
        const policy = log.configuration.policy.queue;
        const defaults = f.LogDdl.defaults(.queue).policy.queue;
        if (policy.lease_ms == defaults.lease_ms and policy.maximum_lease_ms == defaults.maximum_lease_ms) return;
        Graph.hashPart(into, "transit.source.queue-lease.v1");
        var bytes: [8]u8 = undefined;
        std.mem.writeInt(u64, &bytes, policy.lease_ms, .little);
        into.update(&bytes);
        std.mem.writeInt(u64, &bytes, policy.maximum_lease_ms, .little);
        into.update(&bytes);
    }
    pub fn value(self: *const Table) Value {
        return switch (self.kind) {
            .table => .{ .table = self },
            .view => .{ .view = self },
            .stream => .{ .stream = self },
            .queue => .{ .queue = self },
        };
    }
};
pub const Export = struct { name: []const u8, value: Value };
pub const HelperKind = s.HelperKind;
pub const Helper = struct {
    kind: HelperKind,
    ref: Graph.Ref,
    contract: ?Graph.Ref = null,
    bindings: []const Binding = &.{},
    owner: usize = 0,
    schemas: []const SchemaBinding = &.{},
};
pub const ModuleInstance = struct {
    constructor: ?Graph.Ref = null,
    exports: []const Export,
    schemas: []const SchemaBinding = &.{},
};
pub const Variant = struct { definition: Graph.Ref, constructor: usize, fields: []const Value };
pub const Value = union(enum) {
    integer: i64,
    text: []const u8,
    boolean: bool,
    uuid: []const u8,
    timestamptz: []const u8,
    date: []const u8,
    json: []const u8,
    interval: s.Interval,
    numeric: Numeric,
    binary: []const u8,
    identifier: []const u8,
    schema_binding: []const u8,
    type: Scalar,
    module: Graph.Ref,
    helper: Helper,
    nominal: struct { type: Scalar, value: Primitive },
    variant: Variant,
    row: []const Export,
    table: *const Table,
    view: *const Table,
    reference_table: ReferenceTable,
    stream: *const Table,
    queue: *const Table,
    instance: ModuleInstance,
    symbolic: Scalar,
    pub fn scalar(self: Value) ?Scalar {
        return switch (self) {
            .integer => .{ .base = .bigint },
            .text => .{ .base = .text },
            .boolean => .{ .base = .boolean },
            .uuid => .{ .base = .uuid },
            .timestamptz => .{ .base = .timestamptz },
            .date => .{ .base = .date },
            .json => .{ .base = .json },
            .interval => .{ .base = .interval },
            .numeric => |v| .{ .base = .numeric, .numeric = v.type },
            .binary => .{ .base = .binary },
            .nominal => |v| v.type,
            .symbolic => |v| v,
            else => null,
        };
    }
    pub fn primitive(self: Value) !Primitive {
        return switch (self) {
            .integer => |v| .{ .integer = v },
            .text => |v| .{ .text = v },
            .boolean => |v| .{ .boolean = v },
            .uuid => |v| .{ .uuid = v },
            .timestamptz => |v| .{ .timestamptz = v },
            .date => |v| .{ .date = v },
            .json => |v| .{ .json = v },
            .interval => |v| .{ .interval = v },
            .numeric => |v| .{ .numeric = v },
            .binary => |v| .{ .binary = v },
            .nominal => |v| v.value,
            else => error.SourceTypeMismatch,
        };
    }
};
pub const Binding = struct { name: []const u8, value: Value };

pub fn resolve(graph: Graph, file: usize, kind: s.TypeRef) !Scalar {
    return switch (kind) {
        .scalar => |base| .{ .base = base },
        .numeric => |d| try numericScalar(d),
        .named => |name| try domain(graph, try graph.resolve(file, name)),
    };
}
pub fn domain(graph: Graph, ref: Graph.Ref) !Scalar {
    const definition = graph.getDefinition(ref);
    if (definition.kind != .domain) return error.NotSourceDomain;
    if (definition.domain.?.numeric) |d| _ = try numericScalar(d);
    return .{ .base = definition.domain.?.base, .domain = ref, .numeric = definition.domain.?.numeric };
}
pub fn numericScalar(d: s.NumericType) !Scalar {
    try (f.Types.Type{ .decimal = d }).validate(.{});
    return .{ .base = .numeric, .numeric = d };
}
pub fn field(graph: Graph, file: usize, kind: s.Kind) !Scalar {
    return switch (kind) {
        .integer => .{ .base = .bigint },
        .text => .{ .base = .text },
        .boolean => .{ .base = .boolean },
        .uuid => .{ .base = .uuid },
        .timestamptz => .{ .base = .timestamptz },
        .date => .{ .base = .date },
        .json => .{ .base = .json },
        .interval => .{ .base = .interval },
        .numeric => |d| try numericScalar(d),
        .binary => .{ .base = .binary },
        .named => |name| try domain(graph, try graph.resolve(file, name)),
        else => error.UnsupportedVariantField,
    };
}
pub fn constructor(graph: Graph, file: usize, name: s.Name) !struct { definition: Graph.Ref, index: usize } {
    const type_name: s.Name = if (name.constructor != null) .{ .qualifier = name.qualifier, .member = name.member } else .{ .member = name.qualifier orelse return error.InvalidVariantConstructor };
    const ref = try graph.resolve(file, type_name);
    const definition = graph.getDefinition(ref);
    if (definition.kind != .variant) return error.InvalidVariantConstructor;
    const selected = name.constructor orelse name.member;
    for (definition.constructors, 0..) |item, i| if (std.mem.eql(u8, item.name, selected)) return .{ .definition = ref, .index = i };
    return error.UnknownVariantConstructor;
}
pub fn validate(graph: Graph, a: std.mem.Allocator, file_at: *usize, offset: *usize, work: *usize, limit: usize) !void {
    var identities: std.StringHashMap(void) = .init(a);
    defer identities.deinit();
    for (graph.files, 0..) |file, i| for (file.definitions) |definition| {
        if (work.* == limit) return error.BuildWorkLimit;
        work.* += 1;
        file_at.* = i;
        offset.* = definition.span.start;
        if (definition.domain) |value| {
            if (value.numeric) |d| _ = try numericScalar(d);
            if (!std.unicode.utf8ValidateSlice(value.identity)) return error.InvalidDomainIdentity;
            if ((try identities.getOrPut(value.identity)).found_existing) return error.DuplicateDomainIdentity;
        }
        for (definition.constructors) |item| for (item.fields) |parameter| {
            if (work.* == limit) return error.BuildWorkLimit;
            work.* += 1;
            _ = try field(graph, i, parameter.kind);
        };
    };
}
pub fn signature(graph: Graph, file: usize, columns: []const s.Column, table: *const Table, context: *@import("SourceDiagnostic.zig").Context) !void {
    if (columns.len != table.schema.columns.len or table.schema.integrity.checks.len != 0) return error.TableInterfaceMismatch;
    var key: usize = 0;
    for (columns, table.schema.columns, table.domains) |expected, actual, actual_domain| {
        const ty = try resolve(graph, file, expected.type);
        context.column = expected.name;
        context.expected = ty.label(graph);
        context.actual = if (actual_domain) |ref| graph.getDefinition(ref).domain.?.identity else @tagName(actual.type);
        if (!std.mem.eql(u8, expected.name, actual.name) or !try ty.physical().eql(actual.type) or !std.meta.eql(ty.domain, actual_domain) or
            expected.nullable != actual.nullable or !std.mem.eql(u8, expected.collation, @tagName(actual.collation)) or actual.default != null or actual.max_characters != null or
            actual.semantics.rounding != null or actual.semantics.metric != null or actual.semantics.timezone != null) return error.TableInterfaceMismatch;
        if (expected.primary) {
            if (key == table.schema.primary_key.len or table.schema.primary_key[key] != actual.id) return error.TableInterfaceMismatch;
            key += 1;
        }
    }
    if (key != table.schema.primary_key.len) return error.TableInterfaceMismatch;
}
pub fn hashValue(value: Value, graph: Graph, into: *std.crypto.hash.sha2.Sha256, depth: usize) !void {
    if (depth >= 64) return error.SourceDepthLimit;
    Graph.hashPart(into, @tagName(value));
    switch (value) {
        .integer => |v| {
            var bytes: [8]u8 = undefined;
            std.mem.writeInt(i64, &bytes, v, .little);
            into.update(&bytes);
        },
        .numeric => |v| {
            into.update(&.{ v.type.precision, v.type.scale });
            var bytes: [16]u8 = undefined;
            std.mem.writeInt(i128, &bytes, v.coefficient, .little);
            into.update(&bytes);
        },
        .boolean => |v| into.update(&.{@intFromBool(v)}),
        .interval => |v| {
            var bytes: [16]u8 = undefined;
            std.mem.writeInt(i32, bytes[0..4], v.months, .little);
            std.mem.writeInt(i32, bytes[4..8], v.days, .little);
            std.mem.writeInt(i64, bytes[8..16], v.nanos, .little);
            into.update(&bytes);
        },
        .text, .uuid, .timestamptz, .date, .json, .binary, .identifier, .schema_binding => |v| Graph.hashPart(into, v),
        .type, .symbolic => |v| v.hash(graph, into),
        .nominal => |v| {
            v.type.hash(graph, into);
            switch (v.value) {
                inline else => |payload, tag| try hashValue(@unionInit(Value, @tagName(tag), payload), graph, into, depth + 1),
            }
        },
        .module => |ref| {
            Graph.hashPart(into, graph.sources[ref.file].package);
            Graph.hashPart(into, graph.sources[ref.file].path);
            Graph.hashPart(into, graph.getDefinition(ref).name);
        },
        .helper => |h| {
            Graph.hashPart(into, @tagName(h.kind));
            try hashValue(.{ .module = h.ref }, graph, into, depth + 1);
            if (h.contract) |contract| {
                Graph.hashPart(into, "transit.source.callable.v1");
                try hashValue(.{ .module = contract }, graph, into, depth + 1);
                for (h.schemas) |schema| {
                    Graph.hashPart(into, schema.logical);
                    Graph.hashPart(into, schema.concrete);
                }
            }
        },
        .variant => |v| {
            try hashValue(.{ .module = v.definition }, graph, into, depth + 1);
            Graph.hashPart(into, graph.getDefinition(v.definition).constructors[v.constructor].name);
            for (v.fields) |item| try hashValue(item, graph, into, depth + 1);
        },
        .row => |fields| for (fields) |item| {
            Graph.hashPart(into, item.name);
            try hashValue(item.value, graph, into, depth + 1);
        },
        .table, .view, .stream, .queue => |table| {
            Graph.hashPart(into, table.schema_name);
            Graph.hashPart(into, table.name);
            into.update(&try table.schema.fingerprint());
            if (table.view_digest) |digest| into.update(&digest);
            table.hashLogPolicy(into);
            for (table.schema.columns, table.domains) |column, ref| {
                Graph.hashPart(into, column.name);
                if (ref) |d| (try domain(graph, d)).hash(graph, into) else Graph.hashPart(into, "raw");
            }
        },
        .reference_table => |ref_tbl| {
            Graph.hashPart(into, "reference_table");
            Graph.hashPart(into, ref_tbl.table.schema_name);
            Graph.hashPart(into, ref_tbl.table.name);
            into.update(&try ref_tbl.table.schema.fingerprint());
            for (ref_tbl.columns) |col| Graph.hashPart(into, col);
        },
        .instance => |inst| {
            if (inst.constructor) |ctor| try hashValue(.{ .module = ctor }, graph, into, depth + 1);
            for (inst.schemas) |sb| {
                Graph.hashPart(into, sb.logical);
                Graph.hashPart(into, sb.concrete);
            }
            for (inst.exports) |item| {
                Graph.hashPart(into, item.name);
                try hashValue(item.value, graph, into, depth + 1);
            }
        },
    }
}

/// Recursive checking may discharge only an already checked symbolic instance.
/// Concrete names, Tables, types and higher-order constructors remain relevant.
pub fn sameSpecialization(left: []const Binding, right: []const Binding) bool {
    if (left.len != right.len) return false;
    for (left, right) |l, r| if (!sameValue(l.value, r.value, 0)) return false;
    return true;
}
fn sameSchemas(left: []const SchemaBinding, right: []const SchemaBinding) bool {
    if (left.len != right.len) return false;
    for (left, right) |l, r| if (!std.mem.eql(u8, l.logical, r.logical) or !std.mem.eql(u8, l.concrete, r.concrete)) return false;
    return true;
}
fn sameValue(left: Value, right: Value, depth: usize) bool {
    if (depth >= 64) return false;
    if (left.scalar()) |kind| return if (right.scalar()) |other| Scalar.eql(kind, other) else false;
    if (std.meta.activeTag(left) != std.meta.activeTag(right)) return false;
    return switch (left) {
        .identifier => |v| std.mem.eql(u8, v, right.identifier),
        .schema_binding => |v| std.mem.eql(u8, v, right.schema_binding),
        .type => |v| Scalar.eql(v, right.type),
        .module => |v| std.meta.eql(v, right.module),
        .helper => |v| v.kind == right.helper.kind and std.meta.eql(v.contract, right.helper.contract) and std.meta.eql(v.ref, right.helper.ref) and v.owner == right.helper.owner and sameSchemas(v.schemas, right.helper.schemas),
        inline .table, .view, .stream, .queue => |v, tag| v == @field(right, @tagName(tag)),
        .reference_table => |v| blk: {
            if (v.table != right.reference_table.table or v.columns.len != right.reference_table.columns.len) break :blk false;
            for (v.columns, right.reference_table.columns) |l, r| if (!std.mem.eql(u8, l, r)) break :blk false;
            break :blk true;
        },
        .variant => |v| blk: {
            if (!std.meta.eql(v.definition, right.variant.definition) or v.constructor != right.variant.constructor or v.fields.len != right.variant.fields.len) break :blk false;
            for (v.fields, right.variant.fields) |l, r| if (!sameValue(l, r, depth + 1)) break :blk false;
            break :blk true;
        },
        .row => |fields| blk: {
            if (fields.len != right.row.len) break :blk false;
            for (fields, right.row) |l, r| if (!std.mem.eql(u8, l.name, r.name) or !sameValue(l.value, r.value, depth + 1)) break :blk false;
            break :blk true;
        },
        .instance => |inst| blk: {
            if (!std.meta.eql(inst.constructor, right.instance.constructor) or !sameSchemas(inst.schemas, right.instance.schemas) or inst.exports.len != right.instance.exports.len) break :blk false;
            for (inst.exports, right.instance.exports) |l, r| if (!std.mem.eql(u8, l.name, r.name) or !sameValue(l.value, r.value, depth + 1)) break :blk false;
            break :blk true;
        },
        else => false,
    };
}
