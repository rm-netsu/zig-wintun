//! Zig wrapper for WinTUN - WireGuard's TUN driver for Windows
//! https://git.zx2c4.com/wintun

const std = @import("std");
const windows = std.os.windows;

pub const Adapter = @import("adapter.zig").Adapter;
pub const Session = @import("session.zig").Session;
pub const raw = @import("raw.zig");

pub const WintunError = error{
    DllNotFound,
    FunctionNotFound,
    InvalidParameter,
    AccessDenied,
    AdapterNotFound,
    BufferOverflow,
    InvalidData,
    OperationFailed,
    OutOfMemory,
    VersionMismatch,
};

var dll_handle: ?windows.HMODULE = null;
var funcs: raw.WintunFunctions = undefined;

/// Initialize the WinTUN library by loading wintun.dll
pub fn init() WintunError!void {
    if (dll_handle != null) return;

    const dll = windows.LoadLibraryW(
        std.unicode.utf8ToUtf16LeStringLiteral("wintun.dll"),
    ) catch {
        return WintunError.DllNotFound;
    };
    dll_handle = dll;

    inline for (std.meta.fields(raw.WintunFunctions)) |field| {
        const proc = windows.kernel32.GetProcAddress(
            dll,
            field.name,
        ) orelse {
            deinit();
            return WintunError.FunctionNotFound;
        };
        @field(funcs, field.name) = @ptrCast(proc);
    }
}

/// Unload the WinTUN library
pub fn deinit() void {
    if (dll_handle) |h| {
        _ = windows.FreeLibrary(h);
        dll_handle = null;
    }
}

/// Get the loaded WinTUN functions
pub fn getFunctions() WintunError!*const raw.WintunFunctions {
    if (dll_handle == null) return WintunError.DllNotFound;
    return &funcs;
}

/// Get the running driver version
pub fn getRunningDriverVersion() WintunError!u32 {
    const f = try getFunctions();
    return f.WintunGetRunningDriverVersion();
}

/// Convert UTF-8 string to null-terminated UTF-16 for Windows API
pub fn utf8ToUtf16Z(allocator: std.mem.Allocator, utf8: []const u8) ![:0]u16 {
    return std.unicode.utf8ToUtf16LeAllocZ(allocator, utf8);
}

test "init and deinit" {
    // This test requires wintun.dll to be present
    init() catch |err| {
        std.debug.print(
            "WinTUN init failed (expected if not on Windows): {}\n",
            .{err},
        );
        return;
    };
    defer deinit();
}
