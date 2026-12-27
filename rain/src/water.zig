//! 앞유리의 물 — 떨어져 붙고, 서로 합치고, 무거워지면 흘러내리며 자취를 남기는 물방울들.
//!
//! 규칙(실제 유리에서 보이는 것):
//!   - 물방울은 표면이 붙드는 힘보다 가벼우면 멈춰 있다. 붙드는 힘은 자리마다 다르고, 젖은 길에서는 약하다 — 그래서
//!     흐르는 물이 앞선 물의 길을 따라간다.
//!   - 닿은 두 물방울은 하나가 된다. 부피는 보존된다.
//!   - 흐르는 물방울은 자취와 작은 구슬을 남기며 그만큼 가벼워진다.
//!   - 와이퍼의 날은 지나간 자리의 물을 전부 걷어, 도는 끝에서 줄기로 내려놓는다.
//!
//! 할당 · 시계 · 입출력이 없다. 같은 seed와 같은 걸음은 언제나 같은 물이다. 얇은 물막(`renderer`의 film)은 GPU가 셈한다.
const std = @import("std");
const glass = @import("glass.zig");
const wiper = @import("wiper.zig");

pub const capacity = 5600;
const max_radius: f32 = 6.2;

pub const Drop = struct {
    at: glass.Point,
    /// 유리에 닿은 원의 반지름(mm). 부피는 세제곱에 비례한다.
    radius: f32,
    /// 아래로 흐르는 빠르기(mm/s). 0이면 붙어 있다.
    speed: f32 = 0,
    drift: f32 = 0,
    /// 다음 구슬을 남길 때까지의 거리(mm).
    until_bead: f32 = 20,
    /// 물방울마다 다른 값 0..1 — 모양과 버릇.
    nature: f32,
    /// 붙은 뒤 지난 시간. 막 떨어진 물방울은 퍼졌다 오므라든다.
    age: f32 = 0,

    fn volume(d: Drop) f32 {
        return d.radius * d.radius * d.radius;
    }
};

/// 한 걸음 동안 흐른 자취.
pub const Trail = struct { from: glass.Point, to: glass.Point, radius: f32 };
/// 빗방울이 젖은 유리를 때려 생긴 물결.
pub const Ripple = struct { at: glass.Point, strength: f32, age: f32 };
pub const ripple_life: f32 = 0.34;

/// 비 — 초당 유리의 물 구역을 때리는 빗방울 수와 큰 방울의 비율.
pub const Rain = struct { per_second: f32 = 620, heavy: f32 = 0.10 };

fn Bounded(comptime T: type, comptime n: usize) type {
    return struct {
        items: [n]T = undefined,
        len: usize = 0,
        const Self = @This();
        /// 가득 차면 버린다 — 한 걸음의 장식(자취 · 물결)이라 잃어도 물의 규칙은 그대로다.
        fn push(s: *Self, x: T) void {
            if (s.len == n) return;
            s.items[s.len] = x;
            s.len += 1;
        }
        pub fn slice(s: *const Self) []const T {
            return s.items[0..s.len];
        }
    };
}

const cell: f32 = 8; // mm — 합치기를 찾는 칸. 가장 큰 물방울의 반지름보다 크다.
const cols: usize = @intFromFloat(@ceil(glass.wet.width / cell));
const rows: usize = @intFromFloat(@ceil(glass.wet.height / cell));
const none = std.math.maxInt(u16);
const track_cell: f32 = 2; // mm — 젖은 길을 기억하는 칸.
const track_cols: usize = @intFromFloat(@ceil(glass.wet.width / track_cell));
const track_rows: usize = @intFromFloat(@ceil(glass.wet.height / track_cell));

pub const Water = struct {
    drops: Bounded(Drop, capacity) = .{},
    trails: Bounded(Trail, 2048) = .{},
    ripples: Bounded(Ripple, 512) = .{},
    /// 젖은 길 0..1.
    track: [track_cols * track_rows]f32 = @splat(0),
    random: std.Random.DefaultPrng,
    owed: f32 = 0,
    /// 날마다 밀고 있는 물의 부피.
    pushed: [wiper.blades.len]f32 = @splat(0),
    heads: [cols * rows]u16 = undefined,
    next: [capacity]u16 = undefined,

    pub fn dry(seed: u64) Water {
        return .{ .random = .init(seed) };
    }

    /// `dt`초만큼 비가 오고 물이 흐른다. 날은 그동안 `blade_from`에서 `blade_to`로 돈다.
    pub fn step(w: *Water, dt: f32, rain: Rain, blade_from: f32, blade_to: f32) void {
        w.trails.len = 0;
        w.agePuddlesAndRipples(dt);
        w.fall(dt, rain);
        w.run(dt);
        w.merge();
        w.sweep(blade_from, blade_to);
        w.leaveGlass();
    }

    fn agePuddlesAndRipples(w: *Water, dt: f32) void {
        const keep = @exp(-dt / 2.6);
        for (&w.track) |*c| c.* *= keep;
        var kept: usize = 0;
        for (w.ripples.items[0..w.ripples.len]) |r| {
            if (r.age + dt >= ripple_life) continue;
            w.ripples.items[kept] = r;
            w.ripples.items[kept].age += dt;
            kept += 1;
        }
        w.ripples.len = kept;
        for (w.drops.items[0..w.drops.len]) |*d| d.age += dt;
    }

    fn fall(w: *Water, dt: f32, rain: Rain) void {
        const r = w.random.random();
        w.owed += rain.per_second * dt;
        while (w.owed >= 1) : (w.owed -= 1) {
            const at: glass.Point = .{
                .u = glass.wet.left + r.float(f32) * glass.wet.width,
                .v = glass.wet.bottom + r.float(f32) * glass.wet.height,
            };
            const heavy = r.float(f32) < rain.heavy;
            const radius: f32 = if (heavy) 2.3 + 1.6 * r.float(f32) else @min(0.45 + 0.62 * r.floatExp(f32), 2.6);
            w.add(.{ .at = at, .radius = radius, .nature = r.float(f32) });
            if (radius > 1.3) w.ripples.push(.{ .at = at, .strength = @min(radius / 3, 1), .age = 0 });
            // 큰 빗방울은 부서지며 둘레에 잔방울을 흩는다.
            if (heavy) for (0..3 + r.uintLessThan(usize, 4)) |_| {
                const a = r.float(f32) * std.math.tau;
                const far = radius * (1.5 + 2.4 * r.float(f32));
                w.add(.{
                    .at = .{ .u = at.u + far * @cos(a), .v = at.v + far * @sin(a) },
                    .radius = 0.3 + 0.45 * r.float(f32),
                    .nature = r.float(f32),
                });
            };
        }
    }

    fn add(w: *Water, d: Drop) void {
        if (!glass.wet.contains(d.at)) return;
        if (w.drops.len < capacity) return w.drops.push(d);
        // 가득 찬 유리: 아무 자리 여덟 가운데 가장 작은 것이 자리를 내준다.
        const r = w.random.random();
        var smallest = r.uintLessThan(usize, capacity);
        for (0..7) |_| {
            const i = r.uintLessThan(usize, capacity);
            if (w.drops.items[i].radius < w.drops.items[smallest].radius) smallest = i;
        }
        w.drops.items[smallest] = d;
    }

    fn run(w: *Water, dt: f32) void {
        const r = w.random.random();
        const before = w.drops.len; // 이 걸음에 남긴 구슬은 다음 걸음부터 흐른다
        for (0..before) |i| {
            var d = w.drops.items[i];
            const wetness = w.trackAt(d.at);
            const grip = holding(d.at) * (1 - 0.42 * wetness);
            if (d.radius <= grip and d.speed < 4) {
                w.drops.items[i].speed = 0;
                continue;
            }
            // 끝 빠르기는 무게와 붙드는 힘의 차이에 비례하고, 길의 거칠기가 멈칫거리게 한다.
            const pull = @max(d.radius * d.radius - grip * grip, 0);
            const stutter = 0.45 + 0.9 * noise(d.at.v * 0.11 + d.nature * 97, d.nature * 31);
            const want = @min(17 * pull * stutter * (1 + 0.8 * wetness), 420);
            d.speed += (want - d.speed) * (1 - @exp(-dt * 7));

            // 젖은 쪽으로 끌리고, 유리의 결을 따라 흔들린다.
            const ahead = d.at.v - d.radius - 2;
            const pull_u = w.trackAt(.{ .u = d.at.u + 4, .v = ahead }) - w.trackAt(.{ .u = d.at.u - 4, .v = ahead });
            const grain = noise(d.at.u * 0.09 + 11, d.at.v * 0.07) - 0.5;
            const want_drift = d.speed * (0.55 * pull_u + 0.75 * grain);
            d.drift += (want_drift - d.drift) * (1 - @exp(-dt * 9));

            const from = d.at;
            d.at.u += d.drift * dt;
            d.at.v -= d.speed * dt;
            const moved = @sqrt((d.at.u - from.u) * (d.at.u - from.u) + (d.at.v - from.v) * (d.at.v - from.v));
            if (moved > 0) {
                w.trails.push(.{ .from = from, .to = d.at, .radius = d.radius * 0.62 });
                w.wetten(d.at);
                var volume = d.volume() - moved * 0.05 * d.radius * (1 - 0.6 * wetness);
                d.until_bead -= moved;
                if (d.until_bead <= 0) {
                    const bead: Drop = .{
                        .at = .{ .u = from.u + (r.float(f32) - 0.5) * d.radius, .v = from.v + d.radius },
                        .radius = @min(0.4 + 0.9 * r.float(f32), d.radius * 0.45),
                        .nature = r.float(f32),
                        .age = 1,
                    };
                    volume -= bead.volume();
                    w.add(bead);
                    d.until_bead = 5 + 22 * r.float(f32);
                }
                d.radius = cubeRoot(@max(volume, 0.02));
            }
            w.drops.items[i] = d;
        }
    }

    /// 닿은 물방울을 합친다. 큰 쪽이 남고, 자리는 부피로 저울질한 가운데다.
    fn merge(w: *Water) void {
        @memset(&w.heads, none);
        for (w.drops.items[0..w.drops.len], 0..) |d, i| {
            const c = cellOf(d.at) orelse {
                w.next[i] = none;
                continue;
            };
            w.next[i] = w.heads[c];
            w.heads[c] = @intCast(i);
        }
        for (0..w.drops.len) |i| {
            var d = w.drops.items[i];
            // 붙어서 오래된 것끼리는 이미 서로를 봤다 — 움직이거나 막 떨어진 것만 본다.
            if (d.radius == 0 or (d.speed == 0 and d.age > 0.05)) continue;
            const cx: i32 = @intFromFloat((d.at.u - glass.wet.left) / cell);
            const cy: i32 = @intFromFloat((d.at.v - glass.wet.bottom) / cell);
            var y = cy - 1;
            while (y <= cy + 1) : (y += 1) {
                var x = cx - 1;
                while (x <= cx + 1) : (x += 1) {
                    if (x < 0 or y < 0 or x >= cols or y >= rows) continue;
                    var j = w.heads[@as(usize, @intCast(y)) * cols + @as(usize, @intCast(x))];
                    while (j != none) : (j = w.next[j]) {
                        const o = w.drops.items[j];
                        if (j == i or o.radius == 0) continue;
                        const du = o.at.u - d.at.u;
                        const dv = o.at.v - d.at.v;
                        const touch = (o.radius + d.radius) * 0.86;
                        if (du * du + dv * dv > touch * touch) continue;
                        d = joined(d, o);
                        w.drops.items[j].radius = 0;
                    }
                }
            }
            w.drops.items[i] = d;
        }
    }

    fn sweep(w: *Water, from: f32, to: f32) void {
        if (from == to) return;
        for (wiper.blades, 0..) |blade, b| {
            const swath = blade.swath(from, to);
            for (w.drops.items[0..w.drops.len]) |*d| {
                if (d.radius == 0 or !swath.contains(d.at)) continue;
                w.pushed[b] += d.volume();
                d.radius = 0;
            }
            w.dryTrack(swath);
            // 도는 끝에서 밀던 물을 날을 따라 줄기로 내려놓는다. 누운 자리의 물은 보닛으로 흘러 유리에 안 남는다.
            const turned = to > from and wiper.far - to < 0.01;
            if (!turned) continue;
            const r = w.random.random();
            var left = @min(w.pushed[b], 2600);
            while (left > 10) {
                const radius = 2.6 + 2.2 * r.float(f32);
                const along = blade.inner + (blade.outer - blade.inner) * @sqrt(r.float(f32));
                w.add(.{ .at = blade.at(wiper.far + 0.012 + 0.05 * r.float(f32), along), .radius = radius, .nature = r.float(f32) });
                left -= radius * radius * radius;
            }
            w.pushed[b] = 0;
        }
    }

    fn dryTrack(w: *Water, swath: wiper.Swath) void {
        for (0..track_rows) |y| for (0..track_cols) |x| {
            const p: glass.Point = .{
                .u = glass.wet.left + (@as(f32, @floatFromInt(x)) + 0.5) * track_cell,
                .v = glass.wet.bottom + (@as(f32, @floatFromInt(y)) + 0.5) * track_cell,
            };
            if (swath.contains(p)) w.track[y * track_cols + x] = 0;
        };
    }

    /// 합쳐져 사라진 것과 유리를 벗어난 것을 치운다.
    fn leaveGlass(w: *Water) void {
        var kept: usize = 0;
        for (w.drops.items[0..w.drops.len]) |d| {
            if (d.radius == 0 or !glass.wet.contains(d.at)) continue;
            w.drops.items[kept] = d;
            kept += 1;
        }
        w.drops.len = kept;
    }

    fn trackIndex(p: glass.Point) ?usize {
        if (!glass.wet.contains(p)) return null;
        const x: usize = @intFromFloat((p.u - glass.wet.left) / track_cell);
        const y: usize = @intFromFloat((p.v - glass.wet.bottom) / track_cell);
        return @min(y, track_rows - 1) * track_cols + @min(x, track_cols - 1);
    }
    fn trackAt(w: *const Water, p: glass.Point) f32 {
        return if (trackIndex(p)) |i| w.track[i] else 0;
    }
    fn wetten(w: *Water, p: glass.Point) void {
        if (trackIndex(p)) |i| w.track[i] = 1;
    }
};

fn joined(a: Drop, b: Drop) Drop {
    const va = a.volume();
    const vb = b.volume();
    const share = vb / (va + vb);
    var d = if (va >= vb) a else b;
    d.at = .{ .u = a.at.u + (b.at.u - a.at.u) * share, .v = a.at.v + (b.at.v - a.at.v) * share };
    d.speed = a.speed + (b.speed - a.speed) * share;
    d.drift = a.drift + (b.drift - a.drift) * share;
    d.radius = @min(cubeRoot(va + vb), max_radius);
    return d;
}

/// 이 자리의 유리가 붙들 수 있는 가장 큰 반지름(mm).
fn holding(p: glass.Point) f32 {
    return 2.05 + 1.25 * noise(p.u * 0.16, p.v * 0.16 + 40);
}

fn cellOf(p: glass.Point) ?usize {
    if (!glass.wet.contains(p)) return null;
    const x: usize = @intFromFloat((p.u - glass.wet.left) / cell);
    const y: usize = @intFromFloat((p.v - glass.wet.bottom) / cell);
    return @min(y, rows - 1) * cols + @min(x, cols - 1);
}

fn cubeRoot(x: f32) f32 {
    return std.math.cbrt(x);
}

/// 0..1의 매끄러운 값 노이즈 — 유리의 결.
fn noise(x: f32, y: f32) f32 {
    const fx = @floor(x);
    const fy = @floor(y);
    const sx = (x - fx) * (x - fx) * (3 - 2 * (x - fx));
    const sy = (y - fy) * (y - fy) * (3 - 2 * (y - fy));
    const ix: i32 = @intFromFloat(fx);
    const iy: i32 = @intFromFloat(fy);
    const lower = lattice(ix, iy) + (lattice(ix + 1, iy) - lattice(ix, iy)) * sx;
    const upper = lattice(ix, iy + 1) + (lattice(ix + 1, iy + 1) - lattice(ix, iy + 1)) * sx;
    return lower + (upper - lower) * sy;
}
fn lattice(x: i32, y: i32) f32 {
    var h: u32 = @as(u32, @bitCast(x)) *% 0x9E3779B1 ^ @as(u32, @bitCast(y)) *% 0x85EBCA77;
    h = (h ^ (h >> 15)) *% 0x2C1B3C6D;
    h = (h ^ (h >> 12)) *% 0x297A2D39;
    return @as(f32, @floatFromInt((h ^ (h >> 15)) >> 8)) / 16777216.0;
}

// ── 검사 ──────────────────────────────────────────────────────────

const beat = 1.0 / 60.0;
const no_rain: Rain = .{ .per_second = 0 };

fn testWater(gpa: std.mem.Allocator) !*Water {
    const w = try gpa.create(Water);
    w.* = .dry(2);
    return w;
}

test "two touching drops become one with the same volume" {
    const w = try testWater(std.testing.allocator);
    defer std.testing.allocator.destroy(w);
    w.add(.{ .at = .{ .u = 0, .v = 0 }, .radius = 1, .nature = 0.5 });
    w.add(.{ .at = .{ .u = 1, .v = 0 }, .radius = 1, .nature = 0.5 });
    w.step(beat, no_rain, 0, 0);
    try std.testing.expectEqual(@as(usize, 1), w.drops.len);
    try std.testing.expectApproxEqAbs(@as(f32, 2), w.drops.items[0].volume(), 0.01);
}

test "a light drop clings, a heavy drop runs down and leaves a trail" {
    const w = try testWater(std.testing.allocator);
    defer std.testing.allocator.destroy(w);
    w.add(.{ .at = .{ .u = -50, .v = 0 }, .radius = 1, .nature = 0.5 });
    w.add(.{ .at = .{ .u = 50, .v = 0 }, .radius = 5, .nature = 0.5 });
    for (0..30) |_| w.step(beat, no_rain, 0, 0);
    try std.testing.expectEqual(@as(f32, 0), w.drops.items[0].at.v);
    try std.testing.expect(w.drops.items[1].at.v < -10);
    try std.testing.expect(w.trails.len > 0);
    try std.testing.expect(w.drops.items[1].radius < 5);
}

test "the blade takes every drop it crosses" {
    const w = try testWater(std.testing.allocator);
    defer std.testing.allocator.destroy(w);
    for (0..240) |_| w.step(beat, .{}, 0, 0);
    const b = wiper.blades[0];
    w.step(beat, no_rain, 0.6, 1.4);
    for (w.drops.slice()) |d| {
        // 이 걸음의 끝에 자리한 물방울은 쓸린 구역 안에 없다(걷은 뒤에는 움직이지 않는다).
        try std.testing.expect(!b.swath(0.6, 1.4).contains(d.at));
    }
}

test "the same seed rains the same water" {
    const a = try testWater(std.testing.allocator);
    defer std.testing.allocator.destroy(a);
    const b = try testWater(std.testing.allocator);
    defer std.testing.allocator.destroy(b);
    for (0..120) |_| {
        a.step(beat, .{}, 0, 0);
        b.step(beat, .{}, 0, 0);
    }
    try std.testing.expectEqualSlices(Drop, a.drops.slice(), b.drops.slice());
}
