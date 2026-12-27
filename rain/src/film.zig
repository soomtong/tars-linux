//! 영화를 튼다 — 각본의 시각을 따라 물을 한 박자씩 셈해 렌더러에 넘긴다. 창과 파일을 모른다.
const std = @import("std");
const dash_clock = @import("dash_clock.zig");
const renderer = @import("renderer.zig");
const story = @import("story.zig");
const water = @import("water.zig");

const beat: f32 = 1.0 / @as(f32, story.beats_per_second);
/// 렌즈 셔터가 열려 있는 시간(90도). 180도면 가장 빠른 날이 제 폭보다 길게 번져 유령처럼 비친다.
const shutter: f32 = beat / 4;

pub const Film = struct {
    r: *renderer.Renderer,
    water: *water.Water,
    /// 지금까지 셈한 박자. 0이면 첫 장면이다. 각본의 길이를 넘으면 처음부터 되풀이하되 유리의 물은 이어진다.
    beats: u32 = 0,

    /// 첫 장면 — 비가 한참 내린 유리에서 시작한다.
    pub fn open(r: *renderer.Renderer, w: *water.Water) Film {
        w.* = .dry(20261227);
        var f: Film = .{ .r = r, .water = w };
        const before: u32 = @intFromFloat(story.raining_before * story.beats_per_second);
        for (0..before) |_| f.soak(-1, -1);
        return f;
    }

    /// 각본의 `beats` 박자까지 물을 흘린다.
    pub fn advance(f: *Film, to: u32) void {
        while (f.beats < to) : (f.beats += 1) {
            const t = story.timeOf(f.beats);
            f.soak(t, t + beat);
        }
    }

    fn soak(f: *Film, from: f32, to: f32) void {
        const a = story.wipe.angle(from);
        const b = story.wipe.angle(to);
        f.water.step(beat, story.rainAt(to), a, b);
        f.r.wet(f.water, beat, a, b, story.wipe.direction(to), story.soaking(to));
    }

    pub fn show(f: *Film, clock: dash_clock.Reading, output: u32) void {
        f.showAt(story.timeOf(f.beats), clock, output);
    }

    /// 유리의 물은 지금 것 그대로, 각본의 `t`초를 그린다.
    pub fn showAt(f: *Film, t: f32, clock: dash_clock.Reading, output: u32) void {
        f.r.draw(story.at(t), clock, story.wipe.angle(t - shutter), f.water, output);
    }
};
