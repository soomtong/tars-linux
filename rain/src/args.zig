//! 명령줄 — 무엇을 바라는지를 값 하나로.
const std = @import("std");

pub const Size = struct { width: u32, height: u32 };

pub const Show = union(enum) {
    /// 화면 가득(tars-fullscreen 아래).
    fullscreen,
    /// 그 크기의 창(TARS 셸의 Wayland 창).
    window: Size,
    /// 창 없이 y4m 영상 파일로. "-"면 표준 출력.
    video: []const u8,
    /// 창 없이 한 순간을 PPM으로.
    still: struct { seconds: f32, path: []const u8 },
};

pub const Args = struct {
    show: Show = .fullscreen,
    /// 파일로 뽑을 때의 크기.
    size: Size = .{ .width = 1920, .height = 1080 },
    /// 이 초까지만 튼다. null이면 화면에서는 되풀이하고, 영상 파일은 한 번이다.
    seconds: ?u32 = null,
    allow_software: bool = false,
};

pub fn parse(argv: []const []const u8) error{Usage}!Args {
    var args: Args = .{};
    var chosen = false;
    var i: usize = 0;
    while (i < argv.len) : (i += 1) {
        const flag = argv[i];
        if (std.mem.eql(u8, flag, "--allow-software")) {
            args.allow_software = true;
            continue;
        }
        i += 1;
        if (i >= argv.len) return error.Usage;
        const value = argv[i];
        if (std.mem.eql(u8, flag, "--size")) {
            args.size = try parseSize(value);
            continue;
        }
        if (std.mem.eql(u8, flag, "--seconds")) {
            const n = std.fmt.parseInt(u32, value, 10) catch return error.Usage;
            if (n == 0) return error.Usage;
            args.seconds = n;
            continue;
        }
        if (chosen) return error.Usage; // 보일 곳은 하나다
        chosen = true;
        if (std.mem.eql(u8, flag, "--window")) {
            args.show = .{ .window = try parseSize(value) };
        } else if (std.mem.eql(u8, flag, "--video")) {
            args.show = .{ .video = value };
        } else if (std.mem.eql(u8, flag, "--still")) {
            i += 1;
            if (i >= argv.len) return error.Usage;
            const seconds = std.fmt.parseFloat(f32, value) catch return error.Usage;
            if (!(seconds >= 0 and seconds <= 20)) return error.Usage;
            args.show = .{ .still = .{ .seconds = seconds, .path = argv[i] } };
        } else return error.Usage;
    }
    return args;
}

fn parseSize(text: []const u8) error{Usage}!Size {
    const x = std.mem.findScalar(u8, text, 'x') orelse return error.Usage;
    const w = std.fmt.parseInt(u32, text[0..x], 10) catch return error.Usage;
    const h = std.fmt.parseInt(u32, text[x + 1 ..], 10) catch return error.Usage;
    if (w < 64 or h < 64 or w > 4096 or h > 4096) return error.Usage;
    return .{ .width = w, .height = h };
}

test "no arguments play the film on the whole screen" {
    try std.testing.expectEqual(Show.fullscreen, (try parse(&.{})).show);
}

test "each way to show it, and only one at a time" {
    try std.testing.expectEqual(@as(u32, 640), (try parse(&.{ "--window", "640x400" })).show.window.width);
    try std.testing.expectEqualStrings("-", (try parse(&.{ "--video", "-", "--size", "1280x720" })).show.video);
    const still = (try parse(&.{ "--still", "10.4", "a.ppm", "--allow-software" }));
    try std.testing.expectEqual(@as(f32, 10.4), still.show.still.seconds);
    try std.testing.expect(still.allow_software);
    for ([_][]const []const u8{
        &.{"--window"},         &.{ "--window", "640" },                     &.{ "--window", "9x9" },
        &.{ "--still", "1" },   &.{ "--still", "21", "a" },                  &.{ "--seconds", "0" },
        &.{ "--color", "red" }, &.{ "--window", "640x400", "--video", "-" },
    }) |bad| try std.testing.expectError(error.Usage, parse(bad));
}
