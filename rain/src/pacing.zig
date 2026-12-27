//! 화면의 박자 — 벽시계에서 각본의 박자로, 한 프레임의 값에서 안쪽 해상도로.
const std = @import("std");
const story = @import("story.zig");

/// 시작한 지 `elapsed_ns` 뒤에 보여야 할 박자. 그리기가 늦으면 프레임을 건너뛸 뿐 영화는 20초다.
pub fn beatAt(elapsed_ns: u64) u32 {
    return @intCast(@min(elapsed_ns * story.beats_per_second / std.time.ns_per_s, std.math.maxInt(u32)));
}

/// 어떻게 그릴까. 화면은 60Hz이고 `beats_per_frame`이 2면 초당 30장이다.
pub const Plan = struct { scale: f32, beats_per_frame: u32 };

/// 한 프레임의 시간에서 물과 화면 넘기기의 몫을 뺀 그리기 예산.
fn budget(beats_per_frame: u32) f32 {
    return @as(f32, @floatFromInt(beats_per_frame)) * 1000 / story.beats_per_second - 3.2;
}
/// 물 지도와 넓은 바깥은 안쪽 해상도와 상관없이 드는 몫이다.
const fixed_share: f32 = 0.30;
/// 이보다 작게 그려야 60장이 되면 30장을 고른다 — 영화는 매끄러움보다 또렷함이다.
const sharp_enough: f32 = 0.8;

/// 전체 해상도의 한 프레임이 `full_ms`일 때.
pub fn planFor(full_ms: f32) Plan {
    const smooth = scaleFor(full_ms, budget(1));
    if (smooth >= sharp_enough) return .{ .scale = smooth, .beats_per_frame = 1 };
    return .{ .scale = scaleFor(full_ms, budget(2)), .beats_per_frame = 2 };
}

/// 예산에 드는 안쪽 해상도의 비율. 반보다 작게는 안 간다 — 그 아래는 글자가 뭉개진다.
fn scaleFor(full_ms: f32, budget_ms: f32) f32 {
    if (full_ms <= budget_ms) return 1;
    const fixed = full_ms * fixed_share;
    const wanted = @sqrt(@max(budget_ms - fixed, 0) / (full_ms - fixed));
    return @max(@floor(wanted * 20) / 20, 0.5);
}

test "the film keeps wall time" {
    try std.testing.expectEqual(@as(u32, 0), beatAt(0));
    try std.testing.expectEqual(story.beats, beatAt(20 * std.time.ns_per_s));
}

test "a fast GPU draws every pixel 60 times a second" {
    try std.testing.expectEqual(Plan{ .scale = 1, .beats_per_frame = 1 }, planFor(9));
}

test "a slower GPU keeps the picture sharp and halves the rate" {
    try std.testing.expectEqual(Plan{ .scale = 1, .beats_per_frame = 2 }, planFor(26));
    const p = planFor(45);
    try std.testing.expect(p.beats_per_frame == 2 and p.scale < 1 and p.scale > 0.6);
}

test "never under half" {
    try std.testing.expectEqual(@as(f32, 0.5), planFor(500).scale);
}
