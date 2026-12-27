//! 앞유리 — 운전석 눈에서 본 기울어진 평면. 물에 관한 모든 길이는 이 평면 위의 mm다.
//!
//! 좌표: 눈이 원점, x는 오른쪽, y는 위, z는 앞. 유리 위의 자리는 (u, v) — u는 오른쪽, v는 유리를 따라 위쪽이다.
//! 화면의 자리는 tan 공간(`Ray`)으로 적는다 — 방향 (x, y, 1)의 x · y이고, 해상도와 무관하다.
const std = @import("std");

pub const Point = struct { u: f32, v: f32 };
pub const Ray = struct { x: f32, y: f32 };

/// 눈에서 앞유리까지의 거리(시선 방향, mm).
pub const distance: f32 = 560;
/// 수평면에서 잰 유리의 기울기. 오래된 픽업처럼 선 편이다 — 누울수록 아래쪽 물방울이 납작해 보인다.
pub const rake = std.math.degreesToRadians(52.0);
/// 화면 가로 반쪽의 tan. 가로 시야각 약 44도.
pub const half_width: f32 = 0.4;

/// 물을 셈하는 유리의 범위. 16:10 화면까지의 시야를 여백과 함께 덮는다(아래 검사).
pub const Area = struct {
    left: f32,
    bottom: f32,
    width: f32,
    height: f32,

    pub fn top(a: Area) f32 {
        return a.bottom + a.height;
    }
    pub fn right(a: Area) f32 {
        return a.left + a.width;
    }
    pub fn contains(a: Area, p: Point) bool {
        return p.u >= a.left and p.u < a.right() and p.v >= a.bottom and p.v < a.top();
    }
};
pub const wet: Area = .{ .left = -304, .bottom = -230, .width = 608, .height = 380 };

/// 시선이 유리와 만나는 자리.
pub fn seenThrough(ray: Ray) Point {
    const s = @sin(rake);
    const c = @cos(rake);
    // 평면: dot(n, P - (0,0,distance)) = 0, n = (0, c, s). 위쪽 방향은 (0, s, -c).
    const reach = distance * s / (c * ray.y + s);
    return .{ .u = ray.x * reach, .v = ray.y * reach * s - (reach - distance) * c };
}

test "the wet area covers every ray a 16:10 screen can cast" {
    const half_height = half_width * 10.0 / 16.0;
    for ([_]f32{ -1, 1 }) |sx| for ([_]f32{ -1, 1 }) |sy| {
        try std.testing.expect(wet.contains(seenThrough(.{ .x = sx * half_width, .y = sy * half_height })));
    };
}

test "looking straight ahead meets the glass at its origin" {
    const p = seenThrough(.{ .x = 0, .y = 0 });
    try std.testing.expectApproxEqAbs(@as(f32, 0), p.u, 1e-4);
    try std.testing.expectApproxEqAbs(@as(f32, 0), p.v, 1e-3);
}
