//! 각본 — 새벽 2시, 폭우, 모텔 앞에 세운 차의 운전석. 20초.
//!
//!   0      검은 화면에서 밝아진다. 네온은 물에 번진 붉은 얼룩이다.
//!   wipe   와이퍼가 한 번 갔다 온다.
//!   read   날이 돌아오며 간판을 지난 때부터 1초 동안 NO VACANCY가 읽힌다.
//!   melt   유리에 물이 다시 고여 글자가 흘러내린다.
//!   20     검은 화면.
//!
//! 이 파일은 시각을 받아 그 순간의 상태를 돌려주는 순수 함수다. 물이 실제로 어떻게 고이는지는 `water`가, 어떻게 보이는지는
//! `renderer`가 안다.
const std = @import("std");
const glass = @import("glass.zig");
const motel = @import("motel.zig");
const water = @import("water.zig");
const wiper = @import("wiper.zig");

pub const length: f32 = 20;
/// 시뮬레이션과 영상의 박자. 화면이 느려도 물은 이 박자로 셈한다.
pub const beats_per_second = 60;
pub const beats: u32 = @as(u32, @intFromFloat(length)) * beats_per_second;
/// 첫 장면 전에 비가 이미 내리고 있던 시간.
pub const raining_before: f32 = 9;

pub const wipe: wiper.Wipe = .{ .begins = 9.0, .out = 0.62, .back = 0.66 };
/// 글자가 읽히는 시간.
pub const readable_for: f32 = 1.0;

/// 간판 전체가 맑아지는 시각 — 네 모서리를 돌아오는 날이 다 지난 때. 날이 간판에 안 닿으면 이 영화는 성립하지 않으므로
/// 컴파일이 멈춘다.
pub const sign_clears: f32 = blk: {
    @setEvalBranchQuota(200_000);
    var last: f32 = 0;
    for (motel.sign.corners()) |corner| {
        last = @max(last, wipe.clears(glass.seenThrough(corner)) orelse @compileError("the wiper does not reach the whole sign"));
    }
    break :blk last;
};
/// 글자가 녹기 시작하는 시각.
pub const melts: f32 = sign_clears + readable_for;

pub const Moment = struct {
    t: f32,
    /// 0 검은 화면, 1 다 밝음.
    fade: f32,
    /// 네온 두 낱말의 밝기. 평소 1.
    no: f32,
    vacancy: f32,
    /// 렌즈가 유리의 물에 맞은 정도. 1이면 바깥이 흐리고, 0이면 간판에 맞았다.
    focus_on_water: f32,
    wiper_angle: f32,
    wiping: wiper.Direction,
};

/// 되풀이해 트는 영화의 `beat` 박자가 각본의 몇 초인가. 끝과 처음이 다 검은 화면이라 이음매가 안 보인다.
pub fn timeOf(beat: u32) f32 {
    return @as(f32, @floatFromInt(beat % beats)) / beats_per_second;
}

pub fn at(t: f32) Moment {
    return .{
        .t = t,
        .fade = smooth(0.0, 1.8, t) * (1 - smooth(length - 1.6, length - 0.1, t)),
        .no = neon(t, 3.1),
        .vacancy = neon(t, 11.7),
        .focus_on_water = 1 - smooth(wipe.begins, sign_clears, t) * (1 - smooth(melts - 0.1, melts + 1.6, t)),
        .wiper_angle = wipe.angle(t),
        .wiping = wipe.direction(t),
    };
}

/// 비의 세기. 간판이 읽히는 1초 동안에도 비는 그치지 않는다 — 막 닦인 유리라 아직 덜 덮였을 뿐이다.
pub fn rainAt(t: f32) water.Rain {
    const gust = 1 + 0.18 * @sin(t * 0.9) + 0.10 * @sin(t * 2.3 + 1);
    return .{ .per_second = 900 * gust };
}

/// 닦인 유리에 물막이 다시 덮이는 빠르기(1/s). 막 닦인 유리는 물을 밀어내다가, 글자가 녹는 때부터 한꺼번에 덮인다.
pub fn soaking(t: f32) f32 {
    if (t < wipe.begins) return 0.9;
    return 0.10 + 2.3 * smooth(melts - 0.25, melts + 0.55, t);
}

/// 낡은 네온 — 변압기의 잔떨림과, 정해진 때의 짧은 깜빡임. 글자가 읽히는 동안에는 꺼지지 않는다.
fn neon(t: f32, phase: f32) f32 {
    var level = 1 + 0.035 * @sin(t * 71 + phase) * @sin(t * 13.7 + phase * 2);
    for ([_][2]f32{ .{ 3.35, 0.05 }, .{ 3.47, 0.09 }, .{ 6.6, 0.06 }, .{ 15.2, 0.05 }, .{ 15.34, 0.11 }, .{ 15.6, 0.04 } }) |blink| {
        // NO는 VACANCY보다 조금 늦게, 얕게 흔들린다 — 관이 둘이라서.
        const start = blink[0] + (phase - 3.1) * 0.004;
        if (t >= start and t < start + blink[1]) level *= if (phase > 5) 0.45 else 0.18;
    }
    return level;
}

pub fn smooth(from: f32, to: f32, x: f32) f32 {
    const s = std.math.clamp((x - from) / (to - from), 0, 1);
    return s * s * (3 - 2 * s);
}

test "the film opens and closes on black" {
    try std.testing.expectEqual(@as(f32, 0), at(0).fade);
    try std.testing.expectEqual(@as(f32, 0), at(length).fade);
    try std.testing.expectEqual(@as(f32, 1), at(10).fade);
}

test "the film plays again from its start" {
    try std.testing.expectEqual(@as(f32, 0), timeOf(beats));
    try std.testing.expectEqual(timeOf(630), timeOf(7 * beats + 630));
    try std.testing.expectEqual(wipe.angle(length), wipe.angle(0));
}

test "the returning blade crosses the whole sign, and the reading second fits in the film" {
    const clear = sign_clears;
    try std.testing.expect(clear > wipe.begins + wipe.out and clear < wipe.ends());
    try std.testing.expect(clear + readable_for < length - 3);
}

test "the neon never blinks while it can be read" {
    var t = sign_clears;
    while (t < melts) : (t += 1.0 / 120.0) {
        try std.testing.expect(at(t).no > 0.9 and at(t).vacancy > 0.9);
    }
}
