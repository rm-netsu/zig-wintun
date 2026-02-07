//! Raw C-ABI definitions matching wintun.h

const std = @import("std");
const windows = std.os.windows;

pub const WINTUN_ADAPTER_HANDLE = *opaque {};
pub const WINTUN_SESSION_HANDLE = *opaque {};

pub const WINTUN_MIN_RING_CAPACITY = 0x20000; // 128 KiB
pub const WINTUN_MAX_RING_CAPACITY = 0x4000000; // 64 MiB
pub const WINTUN_MAX_IP_PACKET_SIZE = 0xFFFF;

pub const GUID = extern struct {
    Data1: u32,
    Data2: u16,
    Data3: u16,
    Data4: [8]u8,
};

pub const NET_LUID = extern struct {
    Value: u64,
};

/// Function pointer types matching wintun.h
pub const WintunCreateAdapterFn = *const fn (
    Name: [*:0]const u16,
    TunnelType: [*:0]const u16,
    RequestedGUID: ?*const GUID,
) callconv(.winapi) ?WINTUN_ADAPTER_HANDLE;

pub const WintunOpenAdapterFn = *const fn (
    Name: [*:0]const u16,
) callconv(.winapi) ?WINTUN_ADAPTER_HANDLE;

pub const WintunCloseAdapterFn = *const fn (
    Adapter: WINTUN_ADAPTER_HANDLE,
) callconv(.winapi) void;

pub const WintunDeleteDriverFn =
    *const fn () callconv(.winapi) windows.BOOL;

pub const WintunGetAdapterLUIDFn = *const fn (
    Adapter: WINTUN_ADAPTER_HANDLE,
    Luid: *NET_LUID,
) callconv(.winapi) void;

pub const WintunGetRunningDriverVersionFn =
    *const fn () callconv(.winapi) u32;

pub const WintunSetLoggerFn = *const fn (
    NewLogger: ?*const fn (
        Level: u32,
        Timestamp: u64,
        Message: [*:0]const u16,
    ) callconv(.winapi) void,
) callconv(.winapi) void;

pub const WintunStartSessionFn = *const fn (
    Adapter: WINTUN_ADAPTER_HANDLE,
    Capacity: u32,
) callconv(.winapi) ?WINTUN_SESSION_HANDLE;

pub const WintunEndSessionFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
) callconv(.winapi) void;

pub const WintunGetReadWaitEventFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
) callconv(.winapi) windows.HANDLE;

pub const WintunReceivePacketFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
    PacketSize: *u32,
) callconv(.winapi) ?[*]u8;

pub const WintunReleaseReceivePacketFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
    Packet: [*]const u8,
) callconv(.winapi) void;

pub const WintunAllocateSendPacketFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
    PacketSize: u32,
) callconv(.winapi) ?[*]u8;

pub const WintunSendPacketFn = *const fn (
    Session: WINTUN_SESSION_HANDLE,
    Packet: [*]const u8,
) callconv(.winapi) void;

/// Struct holding all WinTUN function pointers
pub const WintunFunctions = struct {
    WintunCreateAdapter: WintunCreateAdapterFn,
    WintunOpenAdapter: WintunOpenAdapterFn,
    WintunCloseAdapter: WintunCloseAdapterFn,
    WintunDeleteDriver: WintunDeleteDriverFn,
    WintunGetAdapterLUID: WintunGetAdapterLUIDFn,
    WintunGetRunningDriverVersion: WintunGetRunningDriverVersionFn,
    WintunSetLogger: WintunSetLoggerFn,
    WintunStartSession: WintunStartSessionFn,
    WintunEndSession: WintunEndSessionFn,
    WintunGetReadWaitEvent: WintunGetReadWaitEventFn,
    WintunReceivePacket: WintunReceivePacketFn,
    WintunReleaseReceivePacket: WintunReleaseReceivePacketFn,
    WintunAllocateSendPacket: WintunAllocateSendPacketFn,
    WintunSendPacket: WintunSendPacketFn,
};

/// Log levels
pub const LogLevel = enum(u32) {
    Info = 0,
    Warn = 1,
    Err = 2,
};
