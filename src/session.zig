//! WinTUN Session wrapper for packet I/O

const std = @import("std");
const windows = std.os.windows;
const root = @import("root.zig");
const raw = @import("raw.zig");

pub const Session = struct {
    handle: raw.WINTUN_SESSION_HANDLE,

    /// Start a new session on the given adapter
    pub fn start(adapter: raw.WINTUN_ADAPTER_HANDLE, capacity: u32) !Session {
        const funcs = try root.getFunctions();

        const clamped_capacity = std.math.clamp(
            capacity,
            raw.WINTUN_MIN_RING_CAPACITY,
            raw.WINTUN_MAX_RING_CAPACITY,
        );

        const handle = funcs.WintunStartSession(
            adapter,
            clamped_capacity,
        ) orelse {
            return root.WintunError.OperationFailed;
        };

        return .{ .handle = handle };
    }

    /// End the session
    pub fn end(self: *Session) void {
        const funcs = root.getFunctions() catch return;
        funcs.WintunEndSession(self.handle);
        self.* = undefined;
    }

    /// Get the read wait event handle for async I/O
    pub fn getReadWaitEvent(self: *const Session) !windows.HANDLE {
        const funcs = try root.getFunctions();
        return funcs.WintunGetReadWaitEvent(self.handle);
    }

    /// Receive a packet (zero-copy). Returns null if no packet available.
    /// Call releaseReceivePacket when done with the data.
    pub fn receivePacket(self: *const Session) !?Packet {
        const funcs = try root.getFunctions();
        var size: u32 = 0;

        const ptr = funcs.WintunReceivePacket(
            self.handle,
            &size,
        ) orelse {
            return null;
        };

        return .{
            .data = ptr[0..size],
            .session = self.handle,
        };
    }

    /// Allocate buffer for sending a packet (zero-copy)
    pub fn allocateSendPacket(self: *const Session, size: u32) ![]u8 {
        const funcs = try root.getFunctions();

        if (size > raw.WINTUN_MAX_IP_PACKET_SIZE) {
            return root.WintunError.InvalidParameter;
        }

        const ptr = funcs.WintunAllocateSendPacket(
            self.handle,
            size,
        ) orelse {
            return root.WintunError.BufferOverflow;
        };

        return ptr[0..size];
    }

    /// Send a previously allocated packet
    pub fn sendPacket(self: *const Session, packet: []const u8) !void {
        const funcs = try root.getFunctions();
        funcs.WintunSendPacket(self.handle, packet.ptr);
    }

    /// Send data by allocating and copying
    pub fn send(self: *const Session, data: []const u8) !void {
        const buf = try self.allocateSendPacket(@intCast(data.len));
        @memcpy(buf, data);
        try self.sendPacket(buf);
    }
};

/// A received packet that must be released
pub const Packet = struct {
    data: []u8,
    session: raw.WINTUN_SESSION_HANDLE,

    /// Release the packet back to the ring buffer
    pub fn release(self: *const Packet) void {
        const funcs = root.getFunctions() catch return;
        funcs.WintunReleaseReceivePacket(
            self.session,
            self.data.ptr,
        );
    }
};
