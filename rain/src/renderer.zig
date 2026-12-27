//! 렌더러 — domain의 상태(각본의 한 순간 · 유리의 물)를 받아 GPU로 그린다. 시계도 창도 모른다.
//!
//!   한 번   trace(바깥의 빛, path tracing) · cabin(차 안) → denoise(잡음 제거 · 바닥의 결)
//!   박자마다 film(유리의 얇은 물 — 앞 박자의 것에서 이어진다)
//!   프레임마다 drop → height(물의 두께) · scene(이 순간의 바깥) → bokeh(초점, 흐릴 때만) → composite(물을 지난 시선) → 번짐 → grade
const std = @import("std");
const gl_api = @import("gl.zig");
const Gl = gl_api.Gl;
const pass = @import("pass.zig");
const Pass = pass.Pass;
const Target = pass.Target;
const Texture = pass.Texture;
const dash_clock = @import("dash_clock.zig");
const glass = @import("glass.zig");
const motel = @import("motel.zig");
const story = @import("story.zig");
const water = @import("water.zig");
const wiper = @import("wiper.zig");

pub const Size = struct { width: i32, height: i32 };

/// 빛을 쌓는 표본 수. 고른 표본과 잡음 제거(denoise) 덕에 이만큼이면 2,000겹과 눈으로 구별되지 않는다(plan RN-M1).
pub const exposures = 40;
const cabin_samples = 64;
/// 물 지도. 유리 1mm에 약 3.4칸.
const wet_size: Size = .{ .width = 2048, .height = 1280 };
const film_size: Size = .{ .width = 1024, .height = 640 };
/// 물방울이 거꾸로 맺는 넓은 바깥. 방울 안에 줄어 비치므로 거칠어도 된다.
const wide_size: Size = .{ .width = 720, .height = 414 };
const wide_extent = [2]f32{ 2.0, 1.15 };
/// 간판에 초점이 맞았을 때 시계가 흐려지는 원반의 반지름(tan). 바깥이 흐려지는 값(0.0062)보다 작다 — 그만큼이면 숫자가 얼룩이 된다.
const clock_blur = 0.0042;
/// 흐림 원반의 반지름이 이 화소 수를 넘으면 바깥을 반의 해상도로 그린다.
const coarse_from = 6;
const bloom_levels = 6;

const None = struct {};
const Trace = struct { lattice: Texture, extent: [2]f32, sample: f32 };
const Denoise = struct { calm: Texture, neon: Texture, step: f32, samples: f32, extent: [2]f32, last: f32, lattice: Texture };
const Scene = struct { lattice: Texture, calm: Texture, neon: Texture, extent: [2]f32, samples: f32, time: f32, power: [2]f32, base: f32 };
const Bokeh = struct { scene: Texture, radius: [2]f32, lod: f32 };
const Film = struct { lattice: Texture, film: Texture, texel: [2]f32, dt: f32, growth: f32, blade: [2]f32, residue: f32 };
const Height = struct { lattice: Texture, pool: Texture, film: Texture, time: f32 };
const Composite = struct {
    near: Texture,
    wide: Texture,
    height: Texture,
    film: Texture,
    lit: Texture,
    from: Texture,
    screen: [2]f32,
    near_extent: [2]f32,
    wide_extent: [2]f32,
    near_size: f32,
    smear: f32,
    wide_size: f32,
    sway: [2]f32,
    blade: [2]f32,
    cabin_samples: f32,
    time: f32,
    defocus: f32,
    clock: [2]f32,
    neon: f32,
};
const Down = struct { source: Texture, texel: [2]f32 };
const Up = struct { source: Texture, texel: [2]f32, gain: f32 };
const Grade = struct { image: Texture, bloom: Texture, exposure: f32, fade: f32, frame: f32, aspect: f32 };

const DropInstance = extern struct { u: f32, v: f32, radius: f32, speed: f32, nature: f32, age: f32 };
const TrailInstance = extern struct { from_u: f32, from_v: f32, to_u: f32, to_v: f32, radius: f32 };

pub const Error = error{ ShaderRejected, TargetRefused };

pub const Renderer = struct {
    gl: Gl,
    screen: Size,
    trace: Pass(Trace),
    denoise: Pass(Denoise),
    cabin: Pass(Trace),
    scene: Pass(Scene),
    bokeh: Pass(Bokeh),
    film: Pass(Film),
    trail: Pass(None),
    drop: Pass(None),
    height: Pass(Height),
    composite: Pass(Composite),
    down: Pass(Down),
    up: Pass(Up),
    grade: Pass(Grade),

    plain: u32,
    drops: Instances,
    trails: Instances,

    /// 지금까지 쌓은 빛의 겹.
    exposed: u32 = 0,
    /// 노이즈의 격자.
    lattice: Target,
    /// 유리의 물. `film_now`가 지금의 것이다.
    films: [2]Target,
    film_now: u1 = 0,
    pool: Target,
    thickness: Target,

    picture: Picture,

    /// 물방울을 GPU에 올리려고 펴는 자리.
    scratch: [water.capacity + 512]DropInstance = undefined,

    pub fn init(r: *Renderer, gl: Gl, screen: Size, complaint: *pass.Complaint) Error!void {
        var prelude_buffer: [8192]u8 = undefined;
        const prelude = makePrelude(&prelude_buffer);
        const full: pass.Source = .{ .name = "full.vert", .text = @embedFile("shaders/full.vert.glsl") };
        r.* = .{
            .gl = gl,
            .screen = screen,
            .trace = try .create(gl, prelude, full, shader("trace.frag"), complaint),
            .denoise = try .create(gl, prelude, full, shader("denoise.frag"), complaint),
            .cabin = try .create(gl, prelude, full, shader("cabin.frag"), complaint),
            .scene = try .create(gl, prelude, full, shader("scene.frag"), complaint),
            .bokeh = try .create(gl, prelude, full, shader("bokeh.frag"), complaint),
            .film = try .create(gl, prelude, full, shader("film.frag"), complaint),
            .trail = try .create(gl, prelude, shader("trail.vert"), shader("trail.frag"), complaint),
            .drop = try .create(gl, prelude, shader("drop.vert"), shader("drop.frag"), complaint),
            .height = try .create(gl, prelude, full, shader("height.frag"), complaint),
            .composite = try .create(gl, prelude, full, shader("composite.frag"), complaint),
            .down = try .create(gl, prelude, full, shader("down.frag"), complaint),
            .up = try .create(gl, prelude, full, shader("up.frag"), complaint),
            .grade = try .create(gl, prelude, full, shader("grade.frag"), complaint),
            .plain = undefined,
            .drops = .create(gl, DropInstance, &.{ 4, 2 }),
            .trails = .create(gl, TrailInstance, &.{ 4, 1 }),
            .lattice = undefined,
            .films = undefined,
            .pool = undefined,
            .thickness = undefined,
            .picture = undefined,
        };
        gl.GenVertexArrays(1, @ptrCast(&r.plain));
        gl.Disable(gl_api.DITHER);
        for (&r.films) |*f| f.* = try .create(gl, .{ .width = film_size.width, .height = film_size.height, .format = gl_api.RG16F });
        r.pool = try .create(gl, .{ .width = wet_size.width, .height = wet_size.height, .format = gl_api.RGBA16F });
        r.thickness = try .create(gl, .{ .width = wet_size.width, .height = wet_size.height, .format = gl_api.R16F });
        r.picture = try .create(gl, screen, 1);
        r.lattice = try .create(gl, .{ .width = 256, .height = 256, .format = gl_api.RGBA16F });
        const lattice: Pass(None) = try .create(gl, prelude, full, shader("lattice.frag"), complaint);
        gl.BindVertexArray(r.plain);
        lattice.fill(gl, r.lattice, .{});
    }

    /// 안쪽 해상도를 바꾼다. 화면보다 작게 그려 마지막에 늘린다. 쌓은 빛은 사라지므로 `expose` 앞에 부른다.
    pub fn resize(r: *Renderer, scale: f32) Error!void {
        r.picture.destroy(r.gl);
        r.picture = try .create(r.gl, r.screen, scale);
        r.exposed = 0;
    }

    /// 바깥과 차 안의 빛을 한 겹 더 쌓는다. 그리기 전에 `exposures`번 부르고 `develop`으로 맺는다. 겹마다 GPU가 끝내기를
    /// 기다려, 느린 GPU에서도 한 일이 드라이버의 hang 한도에 닿지 않는다.
    pub fn expose(r: *Renderer) void {
        const gl = r.gl;
        const p = &r.picture;
        const noise = r.lattice.textures[0];
        const sample: f32 = @floatFromInt(r.exposed);
        gl.BindVertexArray(r.plain);
        gl.Enable(gl_api.BLEND);
        gl.BlendEquation(gl_api.FUNC_ADD);
        gl.BlendFunc(gl_api.ONE, gl_api.ONE);
        r.trace.fill(gl, p.near_light, .{ .lattice = noise, .extent = p.near_extent, .sample = sample });
        r.trace.fill(gl, p.wide_light, .{ .lattice = noise, .extent = wide_extent, .sample = sample });
        if (r.exposed < cabin_samples) r.cabin.fill(gl, p.cabin_light, .{ .lattice = noise, .extent = p.screen_extent, .sample = sample });
        gl.Disable(gl_api.BLEND);
        gl.Finish();
        r.exposed += 1;
    }

    /// 쌓은 빛의 잡음을 지우고 그릴 채비를 마친다.
    pub fn develop(r: *Renderer) Error!void {
        const gl = r.gl;
        gl.BindVertexArray(r.plain);
        for ([_]*Target{ &r.picture.near_light, &r.picture.wide_light }, [_][2]f32{ r.picture.near_extent, wide_extent }) |light, extent| {
            var spare: Target = try .create(gl, .{ .width = light.width, .height = light.height, .format = gl_api.RGBA16F, .attachments = 2, .mips = true });
            for ([_]f32{ 1, 2, 4, 8 }) |step| {
                r.denoise.fill(gl, spare, .{
                    .calm = light.textures[0],
                    .neon = light.textures[1],
                    .step = step,
                    .samples = @floatFromInt(r.exposed),
                    .extent = extent,
                    .last = if (step == 8) 1 else 0,
                    .lattice = r.lattice.textures[0],
                });
                std.mem.swap(Target, light, &spare);
                gl.Flush();
            }
            spare.destroy(gl);
        }
        r.picture.near_light.makeMips(r.gl);
        r.picture.wide_light.makeMips(r.gl);
    }

    /// 한 박자의 물을 유리에 올린다.
    pub fn wet(r: *Renderer, w: *const water.Water, dt: f32, blade_from: f32, blade_to: f32, wiping: wiper.Direction, growth: f32) void {
        const gl = r.gl;
        gl.BindVertexArray(r.plain);
        const before = r.films[r.film_now];
        r.film_now ^= 1;
        r.film.fill(gl, r.films[r.film_now], .{
            .lattice = r.lattice.textures[0],
            .film = before.textures[0],
            .texel = before.texel(),
            .dt = dt,
            .growth = growth,
            .blade = .{ blade_from, blade_to },
            // 가는 날은 두꺼운 물을 다 못 걷고, 돌아오는 날이 마저 걷는다.
            .residue = if (wiping == .out) 0.80 else 0.05,
        });
        const trails = w.trails.slice();
        if (trails.len == 0) return;
        var instances: [2048]TrailInstance = undefined;
        for (trails, 0..) |t, i| instances[i] = .{ .from_u = t.from.u, .from_v = t.from.v, .to_u = t.to.u, .to_v = t.to.v, .radius = t.radius };
        gl.Enable(gl_api.BLEND);
        gl.BlendEquation(gl_api.MAX);
        r.trail.use(gl, .{});
        r.trails.draw(gl, std.mem.sliceAsBytes(instances[0..trails.len]), trails.len);
        gl.Disable(gl_api.BLEND);
    }

    /// 이 순간을 `output`(0이면 화면)에 그린다.
    pub fn draw(r: *Renderer, now: story.Moment, clock: dash_clock.Reading, shutter_from: f32, w: *const water.Water, output: u32) void {
        const gl = r.gl;
        const p = &r.picture;
        r.pourDrops(w);
        gl.BindVertexArray(r.plain);
        r.height.fill(gl, r.thickness, .{ .lattice = r.lattice.textures[0], .pool = r.pool.textures[0], .film = r.films[r.film_now].textures[0], .time = now.t });

        const blur = 0.0062 * now.focus_on_water; // tan
        const blur_px = blur * @as(f32, @floatFromInt(p.near.width)) / (2 * p.near_extent[0]);
        // 넓게 흐릴 바깥은 반의 해상도로 그린다 — 원반보다 잔 것은 어차피 사라진다.
        const coarse = blur_px >= coarse_from;
        const near = if (coarse) p.near_half else p.near;
        const View = struct { light: Target, to: Target, extent: [2]f32, base: f32 };
        for ([_]View{
            .{ .light = p.near_light, .to = near, .extent = p.near_extent, .base = if (coarse) 1 else 0 },
            .{ .light = p.wide_light, .to = p.wide, .extent = wide_extent, .base = 0 },
        }) |view| {
            r.scene.fill(gl, view.to, .{
                .lattice = r.lattice.textures[0],
                .calm = view.light.textures[0],
                .neon = view.light.textures[1],
                .extent = view.extent,
                .samples = @floatFromInt(r.exposed),
                .time = now.t,
                .power = .{ now.no, now.vacancy },
                .base = view.base,
            });
            view.to.makeMips(gl);
        }
        // 초점이 간판에 맞았으면 흐릴 것이 없다 — 방금 그린 판을 그대로 읽는다.
        var outside = near;
        if (blur_px > 0.25) {
            outside = if (coarse) p.focused_half else p.focused;
            r.bokeh.fill(gl, outside, .{
                .scene = near.textures[0],
                .radius = .{ blur / (2 * p.near_extent[0]), blur / (2 * p.near_extent[1]) },
                // 표본 사이의 틈을 메울 만큼 거친 mip.
                .lod = @max(@log2(blur_px * 0.33) - @as(f32, if (coarse) 1 else 0), 0),
            });
            outside.makeMips(gl);
        }

        r.composite.fill(gl, p.image, .{
            .near = outside.textures[0],
            .wide = p.wide.textures[0],
            .height = r.thickness.textures[0],
            .film = r.films[r.film_now].textures[0],
            .lit = p.cabin_light.textures[0],
            .from = p.cabin_light.textures[1],
            .screen = p.screen_extent,
            .near_extent = p.near_extent,
            .wide_extent = wide_extent,
            .near_size = @as(f32, @floatFromInt(outside.width)) / (2 * p.near_extent[0]),
            .smear = @log2(@as(f32, @floatFromInt(outside.width)) / 1920) + 3.2,
            .wide_size = @as(f32, @floatFromInt(wide_size.width)) / (2 * wide_extent[0]),
            .sway = .{ 1.3 * @sin(now.t * 0.71) + 0.5 * @sin(now.t * 1.9), 1.0 * @sin(now.t * 0.93 + 1) + 0.35 * @sin(now.t * 2.3) },
            .blade = .{ shutter_from, now.wiper_angle },
            .cabin_samples = @floatFromInt(@min(r.exposed, cabin_samples)),
            .time = now.t,
            .defocus = clock_blur * (1 - now.focus_on_water),
            .clock = .{ @floatFromInt(clock.digits()), if (clock.pm) 1 else 0 },
            .neon = 0.25 * now.no + 0.75 * now.vacancy,
        });

        var source = p.image;
        for (p.bloom) |level| {
            r.down.fill(gl, level, .{ .source = source.textures[0], .texel = source.texel() });
            source = level;
        }
        gl.Enable(gl_api.BLEND);
        gl.BlendEquation(gl_api.FUNC_ADD);
        gl.BlendFunc(gl_api.ONE, gl_api.ONE);
        var i: usize = bloom_levels - 1;
        while (i > 0) : (i -= 1) {
            r.up.fill(gl, p.bloom[i - 1], .{ .source = p.bloom[i].textures[0], .texel = p.bloom[i].texel(), .gain = 0.82 });
        }
        gl.Disable(gl_api.BLEND);

        const screen: Target = .{ .fbo = output, .width = r.screen.width, .height = r.screen.height };
        r.grade.fill(gl, screen, .{
            .image = p.image.textures[0],
            .bloom = p.bloom[0].textures[0],
            .exposure = 2.1,
            .fade = now.fade,
            .frame = @mod(@round(now.t * 24), 997),
            .aspect = @as(f32, @floatFromInt(r.screen.width)) / @as(f32, @floatFromInt(r.screen.height)),
        });
    }

    fn pourDrops(r: *Renderer, w: *const water.Water) void {
        var n: usize = 0;
        for (w.drops.slice()) |d| {
            r.scratch[n] = .{ .u = d.at.u, .v = d.at.v, .radius = d.radius, .speed = d.speed, .nature = d.nature, .age = d.age };
            n += 1;
        }
        for (w.ripples.slice()) |x| {
            r.scratch[n] = .{ .u = x.at.u, .v = x.at.v, .radius = x.strength, .speed = -@max(x.age, 1e-3), .nature = 0, .age = 1 };
            n += 1;
        }
        const gl = r.gl;
        r.pool.clear(gl);
        gl.Enable(gl_api.BLEND);
        gl.BlendEquation(gl_api.FUNC_ADD);
        gl.BlendFunc(gl_api.ONE, gl_api.ONE);
        r.drop.use(gl, .{});
        r.drops.draw(gl, std.mem.sliceAsBytes(r.scratch[0..n]), n);
        gl.Disable(gl_api.BLEND);
    }
};

/// 안쪽 해상도에 매인 판들.
const Picture = struct {
    screen_extent: [2]f32,
    near_extent: [2]f32,
    near_light: Target,
    wide_light: Target,
    cabin_light: Target,
    near: Target,
    near_half: Target,
    focused: Target,
    focused_half: Target,
    wide: Target,
    image: Target,
    bloom: [bloom_levels]Target,

    fn create(gl: Gl, screen: Size, scale: f32) Error!Picture {
        const w: i32 = @max(@as(i32, @intFromFloat(@round(@as(f32, @floatFromInt(screen.width)) * scale))), 64);
        const h: i32 = @max(@as(i32, @intFromFloat(@round(@as(f32, @floatFromInt(screen.height)) * scale))), 64);
        const half_height = glass.half_width * @as(f32, @floatFromInt(h)) / @as(f32, @floatFromInt(w));
        const margin = 1.16; // 물이 조금 꺾은 시선까지 또렷한 판에 둔다
        const f16x4 = gl_api.RGBA16F;
        const packed_hdr = gl_api.R11F_G11F_B10F;
        var p: Picture = .{
            .screen_extent = .{ glass.half_width, half_height },
            .near_extent = .{ glass.half_width * margin, half_height * margin },
            .near_light = try .create(gl, .{ .width = w, .height = h, .format = f16x4, .attachments = 2, .mips = true }),
            .wide_light = try .create(gl, .{ .width = wide_size.width, .height = wide_size.height, .format = f16x4, .attachments = 2, .mips = true }),
            // 눈 가까이라 어차피 흐리다 — 반의 해상도로 표본을 네 배 아낀다.
            .cabin_light = try .create(gl, .{ .width = @divTrunc(w, 2), .height = @divTrunc(h, 2), .format = f16x4, .attachments = 2 }),
            .near = try .create(gl, .{ .width = w, .height = h, .format = packed_hdr, .mips = true }),
            .focused = try .create(gl, .{ .width = w, .height = h, .format = packed_hdr, .mips = true }),
            .near_half = try .create(gl, .{ .width = @divTrunc(w, 2), .height = @divTrunc(h, 2), .format = packed_hdr, .mips = true }),
            .focused_half = try .create(gl, .{ .width = @divTrunc(w, 2), .height = @divTrunc(h, 2), .format = packed_hdr, .mips = true }),
            .wide = try .create(gl, .{ .width = wide_size.width, .height = wide_size.height, .format = packed_hdr, .mips = true }),
            .image = try .create(gl, .{ .width = w, .height = h, .format = packed_hdr }),
            .bloom = undefined,
        };
        for (&p.bloom, 1..) |*b, i| b.* = try .create(gl, .{
            .width = @max(w >> @intCast(i), 2),
            .height = @max(h >> @intCast(i), 2),
            .format = packed_hdr,
        });
        return p;
    }

    fn destroy(p: *Picture, gl: Gl) void {
        for ([_]*Target{ &p.near_light, &p.wide_light, &p.cabin_light, &p.near, &p.near_half, &p.focused, &p.focused_half, &p.wide, &p.image }) |t| t.destroy(gl);
        for (&p.bloom) |*b| b.destroy(gl);
    }
};

/// 네 꼭짓점 띠를 여러 번 — 자리마다 instance 하나.
const Instances = struct {
    vao: u32 = 0,
    buffer: u32 = 0,

    fn create(gl: Gl, comptime Instance: type, comptime widths: []const i32) Instances {
        var s: Instances = .{};
        gl.GenVertexArrays(1, @ptrCast(&s.vao));
        gl.GenBuffers(1, @ptrCast(&s.buffer));
        gl.BindVertexArray(s.vao);
        gl.BindBuffer(gl_api.ARRAY_BUFFER, s.buffer);
        var offset: usize = 0;
        for (widths, 0..) |width, i| {
            const at: u32 = @intCast(i);
            gl.EnableVertexAttribArray(at);
            gl.VertexAttribPointer(at, width, gl_api.FLOAT, 0, @sizeOf(Instance), offset);
            gl.VertexAttribDivisor(at, 1);
            offset += @as(usize, @intCast(width)) * @sizeOf(f32);
        }
        return s;
    }

    fn draw(s: Instances, gl: Gl, bytes: []const u8, count: usize) void {
        gl.BindVertexArray(s.vao);
        gl.BindBuffer(gl_api.ARRAY_BUFFER, s.buffer);
        gl.BufferData(gl_api.ARRAY_BUFFER, @intCast(bytes.len), bytes.ptr, gl_api.STREAM_DRAW);
        gl.DrawArraysInstanced(gl_api.TRIANGLE_STRIP, 0, 4, @intCast(count));
    }
};

fn shader(comptime name: []const u8) pass.Source {
    return .{ .name = name, .text = @embedFile("shaders/" ++ name ++ ".glsl") };
}

/// domain의 값을 GLSL 상수로 — 유리 · 날 · 간판의 치수가 한 곳(Zig)에만 있게 한다.
fn makePrelude(buffer: []u8) []const u8 {
    const b = wiper.blades;
    return std.fmt.bufPrint(buffer,
        \\#version 300 es
        \\precision highp float;
        \\precision highp int;
        \\precision highp sampler2D;
        \\const float GLASS_DISTANCE = {d:.4};
        \\const float GLASS_SIN = {d:.7};
        \\const float GLASS_COS = {d:.7};
        \\const vec2 WET_ORIGIN = vec2({d:.4}, {d:.4});
        \\const vec2 WET_SIZE = vec2({d:.4}, {d:.4});
        \\const vec2 BLADE_PIVOT[2] = vec2[2](vec2({d:.4}, {d:.4}), vec2({d:.4}, {d:.4}));
        \\const vec2 BLADE_REACH = vec2({d:.4}, {d:.4});
        \\const float RIPPLE_LIFE = {d:.4};
        \\const float EYE_HEIGHT = {d:.4};
        \\const float LOOK_DOWN = {d:.4};
        \\const vec3 SIGN_CENTER = vec3({d:.4}, {d:.4}, {d:.4});
        \\const vec2 SIGN_HALF = vec2({d:.4}, {d:.4});
        \\{s}
    , .{
        glass.distance,                    @as(f32, @sin(glass.rake)), @as(f32, @cos(glass.rake)),
        glass.wet.left,                    glass.wet.bottom,           glass.wet.width,
        glass.wet.height,                  b[0].pivot.u,               b[0].pivot.v,
        b[1].pivot.u,                      b[1].pivot.v,               b[0].inner,
        b[0].outer,                        water.ripple_life,          motel.eye_height,
        motel.look_down,                   motel.sign.x,               motel.sign.y,
        motel.sign.z,                      motel.sign.half_width,      motel.sign.half_height,
        @embedFile("shaders/common.glsl"),
    }) catch unreachable; // 상수의 길이는 컴파일 때 정해진다
}
