//! WinTUN Adapter wrapper

const std = @import("std");
const windows = std.os.windows;
const root = @import("root.zig");
const raw = @import("raw.zig");
const Session = @import("session.zig").Session;

pub const Adapter = struct {
    handle: raw.WINTUN_ADAPTER_HANDLE,
    allocator: std.mem.Allocator,
    name_buf: ?[:0]u16 = null,
    type_buf: ?[:0]u16 = null,

    /// Create a new WinTUN adapter
    pub fn create(
        allocator: std.mem.Allocator,
        name: []const u8,
        tunnel_type: []const u8,
        requested_guid: ?*const raw.GUID,
    ) !Adapter {
        const funcs = try root.getFunctions();

        const name_w = try root.utf8ToUtf16Z(
            allocator,
            name,
        );
        errdefer allocator.free(name_w);

        const type_w = try root.utf8ToUtf16Z(
            allocator,
            tunnel_type,
        );
        errdefer allocator.free(type_w);

        const handle = funcs.WintunCreateAdapter(
            name_w.ptr,
            type_w.ptr,
            requested_guid,
        ) orelse {
            return root.WintunError.OperationFailed;
        };

        return .{
            .handle = handle,
            .allocator = allocator,
            .name_buf = name_w,
            .type_buf = type_w,
        };
    }

    /// Open an existing WinTUN adapter by name
    pub fn open(allocator: std.mem.Allocator, name: []const u8) !Adapter {
        const funcs = try root.getFunctions();

        const name_w = try root.utf8ToUtf16Z(
            allocator,
            name,
        );
        errdefer allocator.free(name_w);

        const handle = funcs.WintunOpenAdapter(name_w.ptr) orelse {
            return root.WintunError.AdapterNotFound;
        };

        return .{
            .handle = handle,
            .allocator = allocator,
            .name_buf = name_w,
        };
    }

    /// Close the adapter and free resources
    pub fn deinit(self: *Adapter) void {
        const funcs = root.getFunctions() catch return;
        funcs.WintunCloseAdapter(self.handle);

        if (self.name_buf) |buf| self.allocator.free(buf);
        if (self.type_buf) |buf| self.allocator.free(buf);

        self.* = undefined;
    }

    /// Get the adapter's LUID for use with IP Helper API
    pub fn getLUID(self: *const Adapter) !raw.NET_LUID {
        const funcs = try root.getFunctions();
        var luid: raw.NET_LUID = undefined;
        funcs.WintunGetAdapterLUID(self.handle, &luid);
        return luid;
    }

    /// Start a new session with specified ring buffer capacity
    pub fn startSession(self: *const Adapter, capacity: u32) !Session {
        return Session.start(self.handle, capacity);
    }

    /// Start a session with default capacity (4 MiB)
    pub fn startSessionDefault(self: *const Adapter) !Session {
        return self.startSession(0x400000);
    }
};
