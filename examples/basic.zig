//! Basic WinTUN usage example
//! Run as Administrator on Windows

const std = @import("std");
const wintun = @import("wintun");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Initialize WinTUN library
    std.debug.print("Initializing WinTUN...\n", .{});
    try wintun.init();
    defer wintun.deinit();

    // Get driver version
    const version = try wintun.getRunningDriverVersion();
    std.debug.print("WinTUN driver version: {}.{}\n", .{
        (version >> 16) & 0xFFFF,
        version & 0xFFFF,
    });

    // Create adapter
    std.debug.print("Creating adapter...\n", .{});
    var adapter = try wintun.Adapter.create(
        allocator,
        "ZigTunnel",
        "ZigWintun",
        null,
    );
    defer adapter.deinit();

    // Get LUID for IP configuration
    const luid = try adapter.getLUID();
    std.debug.print("Adapter LUID: {x}\n", .{luid.Value});

    // Start session
    std.debug.print("Starting session...\n", .{});
    var session = try adapter.startSessionDefault();
    defer session.end();

    std.debug.print("Session started. Waiting for packets...\n", .{});

    // Main loop - receive and print packets
    const wait_event = try session.getReadWaitEvent();
    var packet_count: u32 = 0;

    while (packet_count < 10) {
        // Wait for packet with 5 second timeout
        const result = std.os.windows.kernel32.WaitForSingleObject(
            wait_event,
            5000,
        );

        if (result == std.os.windows.WAIT_OBJECT_0) {
            // Packet available
            while (try session.receivePacket()) |packet| {
                defer packet.release();

                packet_count += 1;
                std.debug.print(
                    "Received packet #{}: {} bytes\n",
                    .{ packet_count, packet.data.len },
                );

                // Print first 32 bytes as hex
                const preview_len = @min(packet.data.len, 32);
                std.debug.print("  Data: ", .{});
                for (packet.data[0..preview_len]) |byte| {
                    std.debug.print("{x:0>2} ", .{byte});
                }
                std.debug.print("\n", .{});
            }
        } else {
            std.debug.print("Timeout waiting for packet\n", .{});
        }
    }

    std.debug.print("Done!\n", .{});
}
