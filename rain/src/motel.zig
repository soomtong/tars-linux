//! 앞유리 너머 — 주차장, 이층 모텔, 다리 둘로 선 NO VACANCY 간판. 단위는 m, 눈의 발밑이 원점, z가 앞이다.
//! 셰이더(trace.glsl)와 각본(story.zig)이 같은 값을 쓴다 — 셰이더 쪽 상수는 `renderer`가 여기서 만들어 붙인다.
const std = @import("std");
const glass = @import("glass.zig");

pub const eye_height: f32 = 1.35;
/// 시선이 수평에서 내려간 정도(tan). 젖은 바닥의 반사가 계기판 위로 들어오게 한다.
pub const look_down: f32 = 0.03;

pub const Panel = struct {
    x: f32,
    y: f32,
    z: f32,
    half_width: f32,
    half_height: f32,

    /// 눈에서 본 네 모서리(왼아래 · 오른아래 · 왼위 · 오른위).
    pub fn corners(p: Panel) [4]glass.Ray {
        var out: [4]glass.Ray = undefined;
        for (&out, 0..) |*c, i| {
            const sx: f32 = if (i & 1 == 0) -1 else 1;
            const sy: f32 = if (i & 2 == 0) -1 else 1;
            c.* = seen(p.x + sx * p.half_width, p.y + sy * p.half_height, p.z);
        }
        return out;
    }
};

/// 네온 글자가 차지하는 판. 상자는 이보다 조금 크다.
pub const sign: Panel = .{ .x = -0.75, .y = 2.95, .z = 20, .half_width = 2.72, .half_height = 1.12 };

fn seen(x: f32, y: f32, z: f32) glass.Ray {
    // 시선의 기울기만큼 돌린 카메라 좌표.
    const up = y - eye_height;
    const n = @sqrt(1 + look_down * look_down);
    const forward = (z - look_down * up) / n;
    return .{ .x = x / forward, .y = (up + look_down * z) / n / forward };
}

test "the sign stands inside the view, above the dashboard" {
    for (sign.corners()) |c| {
        try std.testing.expect(@abs(c.x) < glass.half_width * 0.6);
        try std.testing.expect(c.y > 0 and c.y < glass.half_width * 9.0 / 16.0);
    }
}
