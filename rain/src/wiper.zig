//! 와이퍼 — 나란히 움직이는 날 둘이 한 번 갔다가 돌아온다.
//!
//! 각은 유리 평면에서 오른쪽(+u)이 0이고 위로 갈수록 커진다. 왼쪽 운전석 차라 날은 누운 자리(`rest`)에서 떠나 왼쪽 기둥
//! 쪽(`far`)까지 갔다가 돌아온다.
const std = @import("std");
const glass = @import("glass.zig");

pub const rest = std.math.degreesToRadians(-6.0);
pub const far = std.math.degreesToRadians(113.0);

/// 날 하나. 축에서 `inner`부터 `outer`까지가 고무가 닿는 자리다.
pub const Blade = struct {
    pivot: glass.Point,
    inner: f32,
    outer: f32,

    /// 날이 `from`에서 `to`로 도는 동안 쓸고 간 부채꼴. 두 각의 차이는 반 바퀴보다 작다.
    pub fn swath(b: Blade, from: f32, to: f32) Swath {
        const lo = @min(from, to);
        const hi = @max(from, to);
        return .{ .blade = b, .lo = .{ @cos(lo), @sin(lo) }, .hi = .{ @cos(hi), @sin(hi) } };
    }

    pub fn at(b: Blade, angle: f32, r: f32) glass.Point {
        return .{ .u = b.pivot.u + r * @cos(angle), .v = b.pivot.v + r * @sin(angle) };
    }
};

/// 쓸고 간 부채꼴. 각을 안 구하고 두 가장자리의 어느 쪽인지만 본다 — 걸음마다 수만 자리를 묻는다.
pub const Swath = struct {
    blade: Blade,
    lo: [2]f32,
    hi: [2]f32,

    pub fn contains(s: Swath, p: glass.Point) bool {
        const du = p.u - s.blade.pivot.u;
        const dv = p.v - s.blade.pivot.v;
        const rr = du * du + dv * dv;
        if (rr < s.blade.inner * s.blade.inner or rr > s.blade.outer * s.blade.outer) return false;
        return s.lo[0] * dv - s.lo[1] * du >= 0 and du * s.hi[1] - dv * s.hi[0] >= 0;
    }
};

pub const blades = [2]Blade{
    .{ .pivot = .{ .u = -46, .v = -245 }, .inner = 70, .outer = 384 },
    .{ .pivot = .{ .u = 398, .v = -245 }, .inner = 70, .outer = 384 },
};

pub const Direction = enum { parked, out, back };

/// 한 번의 왕복. 시각은 초.
pub const Wipe = struct {
    begins: f32,
    out: f32,
    back: f32,

    pub fn ends(w: Wipe) f32 {
        return w.begins + w.out + w.back;
    }

    pub fn direction(w: Wipe, t: f32) Direction {
        if (t < w.begins or t >= w.ends()) return .parked;
        return if (t < w.begins + w.out) .out else .back;
    }

    /// 크랭크가 미는 모양 — 양 끝에서 멈추는 cosine.
    pub fn angle(w: Wipe, t: f32) f32 {
        const reach: f32 = switch (w.direction(t)) {
            .parked => 0,
            .out => crank((t - w.begins) / w.out),
            .back => 1 - crank((t - w.begins - w.out) / w.back),
        };
        return rest + (far - rest) * reach;
    }

    /// 돌아오는 날이 이 자리를 마지막으로 지나는 시각 — 여기부터 그 자리가 맑다. 날이 닿지 않는 자리면 null.
    pub fn clears(w: Wipe, p: glass.Point) ?f32 {
        const dt = 1.0 / 240.0;
        var t = w.ends();
        while (t > w.begins + w.out) : (t -= dt) {
            for (blades) |b| if (b.swath(w.angle(t - dt), w.angle(t)).contains(p)) return t;
        }
        return null;
    }
};

fn crank(s: f32) f32 {
    return 0.5 - 0.5 * @cos(std.math.pi * std.math.clamp(s, 0, 1));
}

test "one wipe leaves the rest angle once and comes back to it" {
    const w: Wipe = .{ .begins = 9, .out = 0.6, .back = 0.6 };
    try std.testing.expectEqual(rest, w.angle(0));
    try std.testing.expectApproxEqAbs(far, w.angle(9.6), 1e-4);
    try std.testing.expectEqual(rest, w.angle(20));
    try std.testing.expectEqual(Direction.parked, w.direction(8.9));
    try std.testing.expectEqual(Direction.out, w.direction(9.3));
    try std.testing.expectEqual(Direction.back, w.direction(9.9));
}

test "a point is crossed only inside the blade's reach" {
    const b = blades[0];
    try std.testing.expect(b.swath(0.9, 1.1).contains(b.at(1.0, 200)));
    try std.testing.expect(b.swath(1.1, 0.9).contains(b.at(1.0, 200)));
    try std.testing.expect(!b.swath(1.1, 1.2).contains(b.at(1.0, 200)));
    try std.testing.expect(!b.swath(0.9, 1.1).contains(b.at(1.0, b.outer + 5)));
}
