//! 읽어 온 RGBA 화면(아래 줄이 먼저)을 파일의 모양으로 — PPM 한 장, y4m(4:4:4, BT.709) 영상. 바이트만 만들고 쓰지는 않는다.
const std = @import("std");

pub fn ppmHeader(buffer: []u8, width: usize, height: usize) []const u8 {
    return std.fmt.bufPrint(buffer, "P6\n{d} {d}\n255\n", .{ width, height }) catch unreachable;
}

/// `out`은 width * height * 3.
pub fn ppmBody(rgba: []const u8, width: usize, height: usize, out: []u8) void {
    for (0..height) |y| for (0..width) |x| {
        const from = ((height - 1 - y) * width + x) * 4;
        @memcpy(out[(y * width + x) * 3 ..][0..3], rgba[from..][0..3]);
    };
}

pub fn y4mHeader(buffer: []u8, width: usize, height: usize, fps: u32) []const u8 {
    return std.fmt.bufPrint(buffer, "YUV4MPEG2 W{d} H{d} F{d}:1 Ip A1:1 C444 XCOLORRANGE=LIMITED\n", .{ width, height, fps }) catch unreachable;
}
pub const y4m_frame = "FRAME\n";

/// `out`은 width * height * 3 — Y, Cb, Cr 판이 차례로.
pub fn y4mBody(rgba: []const u8, width: usize, height: usize, out: []u8) void {
    const n = width * height;
    for (0..height) |y| for (0..width) |x| {
        const px = rgba[((height - 1 - y) * width + x) * 4 ..][0..3];
        const yuv = bt709(px.*);
        const i = y * width + x;
        out[i] = yuv[0];
        out[n + i] = yuv[1];
        out[2 * n + i] = yuv[2];
    };
}

/// 0..255 RGB → 제한 범위 Y'CbCr. 계수는 16비트 고정소수점이다.
fn bt709(rgb: [3]u8) [3]u8 {
    const r: i32 = rgb[0];
    const g: i32 = rgb[1];
    const b: i32 = rgb[2];
    return .{
        @intCast(16 + ((11966 * r + 40254 * g + 4064 * b + 32768) >> 16)),
        @intCast(128 + ((-6596 * r - 22189 * g + 28784 * b + 32768) >> 16)),
        @intCast(128 + ((28784 * r - 26145 * g - 2640 * b + 32768) >> 16)),
    };
}

test "black, white and red land on the BT.709 limited range" {
    try std.testing.expectEqual([3]u8{ 16, 128, 128 }, bt709(.{ 0, 0, 0 }));
    try std.testing.expectEqual([3]u8{ 235, 128, 128 }, bt709(.{ 255, 255, 255 }));
    try std.testing.expectEqual([3]u8{ 63, 102, 240 }, bt709(.{ 255, 0, 0 }));
}

test "the first row of the file is the last row GL read" {
    const rgba = [_]u8{ 1, 2, 3, 255, 4, 5, 6, 255 }; // 1x2, 아래 줄부터
    var out: [6]u8 = undefined;
    ppmBody(&rgba, 1, 2, &out);
    try std.testing.expectEqualSlices(u8, &.{ 4, 5, 6, 1, 2, 3 }, &out);
}
