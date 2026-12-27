//! tars-rain-demo — 새벽 2시, 폭우 속 모텔 앞, 차의 운전석. 20초를 되풀이한다.
//!
//!   tars-fullscreen tars-rain-demo        화면 가득(gpu 묶음 · GPU가 있어야 한다). 시계는 지금 시각이다
//!   tars-rain-demo --window 960x540       TARS 셸의 Wayland 창
//!   tars-rain-demo --video rain.y4m       창 없이 영상 파일로("-"면 표준 출력 — ffmpeg에 잇는다)
//!   tars-rain-demo --still 10.4 a.ppm     한 순간만
//!
//! 이 파일은 잇기만 한다: 인자(args) → 화면(screen_sdl · screen_egl) → GPU 물음(gpu) → 영화(film). 실패는 모두 여기로 올라와
//! 까닭 한 줄과 종료 코드가 된다. 단계 줄(stderr)은 tars-gpu-demo와 같은 꼴이다.
const std = @import("std");
const args_mod = @import("args.zig");
const dash_clock = @import("dash_clock.zig");
const film_mod = @import("film.zig");
const gl_api = @import("gl.zig");
const gpu = @import("gpu.zig");
const pass = @import("pass.zig");
const pacing = @import("pacing.zig");
const picture_file = @import("picture_file.zig");
const renderer = @import("renderer.zig");
const screen_egl = @import("screen_egl.zig");
const screen_sdl = @import("screen_sdl.zig");
const story = @import("story.zig");
const water = @import("water.zig");

const EXIT_FAILED = 1;
const EXIT_USAGE = 2;

const Failure = gpu.Refusal || renderer.Error || screen_sdl.Error || screen_egl.Error || error{ MissingFunction, OutOfMemory, OutputFailed };

/// 실패의 자세한 말이 놓이는 자리.
const Detail = struct {
    complaint: pass.Complaint = .{},
    facts: ?gpu.Facts = null,
    screen: ?screen_sdl.Screen = null,
};

fn say(comptime fmt: []const u8, args: anytype) void {
    std.debug.print("tars-rain-demo: " ++ fmt ++ "\n", args);
}

fn explain(failure: Failure, d: *const Detail) void {
    const driver = if (d.facts) |f| f.renderer else "?";
    const version = if (d.facts) |f| f.version else "?";
    const sdl = if (d.screen) |s| s.reason() else "?";
    switch (failure) {
        error.NoSdl => say("libSDL3.so.0 not found — the gpu bundle is not here", .{}),
        error.NoVideo => say("cannot open the screen: {s} (run it under tars-fullscreen)", .{sdl}),
        error.NoWindow => say("cannot open a window: {s}", .{sdl}),
        error.NoEgl => say("libEGL.so.1 not found — the gpu bundle is not here", .{}),
        error.NoDisplay => say("EGL has no display to render on", .{}),
        error.NoContext => say("this GPU or driver gives no OpenGL ES 3.0 context: {s}", .{sdl}),
        error.MissingFunction => say("the driver ({s}) lacks an OpenGL ES 3.0 function", .{driver}),
        error.SoftwareRenderer => say("no GPU: the driver is {s}, which draws on the CPU (--allow-software runs it anyway)", .{driver}),
        error.TooOld => say("needs OpenGL ES 3.0, the driver ({s}) has {s}", .{ driver, version }),
        error.NoFloatTargets => say("needs EXT_color_buffer_float, the driver ({s}) lacks it", .{driver}),
        error.TexturesTooSmall => say("needs 4096 pixel textures, the driver ({s}) has smaller ones", .{driver}),
        error.ShaderRejected => say("the driver ({s}) refused a shader: {s}", .{ driver, d.complaint.text() }),
        error.TargetRefused => say("the driver ({s}) refused a render target", .{driver}),
        error.OutOfMemory => say("out of memory", .{}),
        error.OutputFailed => say("cannot write the output file", .{}),
    }
}

fn usage() u8 {
    std.debug.print(
        \\usage: tars-rain-demo [--window WxH | --video FILE | --still SECONDS FILE]
        \\                      [--size WxH] [--seconds N] [--allow-software]
        \\  2 AM, a downpour, a parked car outside a motel: a 20 second film drawn
        \\  live on the GPU (OpenGL ES 3.0), over and over until Esc. The dashboard
        \\  clock tells the local time. Run it under tars-fullscreen. --window opens a window in a TARS shell. --video writes y4m (- for
        \\  stdout) and --still one PPM without a window, both at --size (default
        \\  1920x1080). --seconds stops after N seconds; without it a
        \\  file gets the film once. In files the clock says AM 02:00.
        \\
    , .{});
    return EXIT_USAGE;
}

pub fn main(init: std.process.Init) u8 {
    var spans: [16][]const u8 = undefined;
    const vector = init.minimal.args.vector;
    if (vector.len > spans.len + 1) return usage();
    for (vector[1..], 0..) |a, i| spans[i] = std.mem.span(a);
    const args = args_mod.parse(spans[0 .. vector.len - 1]) catch return usage();

    var detail: Detail = .{};
    const result = switch (args.show) {
        .fullscreen => play(init, args, null, &detail),
        .window => |s| play(init, args, .{ s.width, s.height }, &detail),
        .video => |path| record(init, args, path, &detail),
        .still => |s| still(init, args, s.seconds, s.path, &detail),
    };
    const code: u8 = if (result) |_| 0 else |failure| blk: {
        explain(failure, &detail);
        break :blk EXIT_FAILED;
    };
    // main에서 돌아가지 않는다 — glibc의 exit가 부르는 Mesa · LLVM의 소멸자가 탈출 조합의 2초를 넘길 수 있다(DY-M2 plan 결과 4).
    std.c._exit(code);
}

/// 바깥의 빛을 쌓는다. 안쪽 해상도가 정해진 뒤에 한 번. 느린 GPU에서는 몇 초가 걸리므로 그동안에도 끝내라는 말을 듣는다.
fn light(init: std.process.Init, film: *film_mod.Film, screen: ?*const screen_sdl.Screen) renderer.Error!screen_sdl.Asked {
    const from = clock(init);
    for (0..renderer.exposures) |_| {
        film.r.expose();
        const asked = if (screen) |s| s.asked() else .nothing;
        if (asked != .nothing) return asked;
    }
    try film.r.develop();
    say("light ready in {d}ms", .{(clock(init) - from) / 1_000_000});
    return .nothing;
}

/// 물과 렌더러 — 크기가 커서 힙에 둔다. 프로세스와 함께 끝난다.
fn prepare(init: std.process.Init, args: args_mod.Args, lookup: gl_api.Lookup, size: renderer.Size, detail: *Detail) Failure!film_mod.Film {
    const gl = try gl_api.Gl.load(lookup);
    detail.facts = .ask(gl);
    const facts = detail.facts.?;
    say("gl {s} ({s})", .{ facts.renderer, facts.version });
    try facts.check(args.allow_software);
    const arena = init.arena.allocator();
    const r = try arena.create(renderer.Renderer);
    const from = clock(init);
    try r.init(gl, size, &detail.complaint);
    const film: film_mod.Film = .open(r, try arena.create(water.Water));
    gl.Finish();
    say("water ready in {d}ms", .{(clock(init) - from) / 1_000_000});
    return film;
}

// ── 화면에 튼다 ────────────────────────────────────────────────────

fn play(init: std.process.Init, args: args_mod.Args, window: ?[2]u32, detail: *Detail) Failure!void {
    detail.screen = try .find();
    const screen = &detail.screen.?;
    try screen.open(window);
    say("video {s}", .{screen.driver()});
    say("mode {d}x{d}", .{ screen.width, screen.height });
    var film = try prepare(init, args, screen.sdl.GL_GetProcAddress, .{ .width = screen.width, .height = screen.height }, detail);

    const full_ms = try rehearse(init, &film);
    const plan = pacing.planFor(full_ms);
    try film.r.resize(plan.scale);
    say("a full frame takes {d:.1}ms: drawing {d}% of the screen {d} times a second", .{
        full_ms, @as(u32, @intFromFloat(@round(plan.scale * 100))), story.beats_per_second / plan.beats_per_frame,
    });
    var asked = try light(init, &film, screen);

    // 끝내라고 할 때까지 되풀이한다.
    const last: ?u32 = if (args.seconds) |s| s *| story.beats_per_second else null;
    const dash = wallClock();
    say("clock {s} {d:0>2}:{d:0>2}", .{ if (dash.pm) "PM" else "AM", dash.hour, dash.minute });
    const start = clock(init);
    var frames: u64 = 0;
    var shown: ?u32 = null;
    while (asked == .nothing) : (asked = screen.asked()) {
        const now = pacing.beatAt(clock(init) - start);
        if (last) |end| if (now >= end) break;
        const beat = now - now % plan.beats_per_frame;
        if (beat == shown) {
            init.io.sleep(.fromMilliseconds(1), .awake) catch {};
            continue;
        }
        shown = beat;
        film.advance(beat);
        film.show(wallClock(), 0);
        screen.present();
        frames += 1;
    }
    const took = (clock(init) - start) / 1_000_000;
    if (asked != .nothing) say("{t}", .{asked});
    say("frames {d} in {d}ms", .{ frames, took });
    const closing = clock(init);
    screen.close();
    say("shut down in {d}ms", .{(clock(init) - closing) / 1_000_000});
}

/// 한 프레임의 값을 빛 한 겹만으로 잰다. 간판에 초점이 맞은 순간이 가장 비싸다 — 바깥을 온 해상도로 그린다. ms.
fn rehearse(init: std.process.Init, film: *film_mod.Film) renderer.Error!f32 {
    const gl = film.r.gl;
    film.r.expose();
    try film.r.develop();
    film.showAt(story.sign_clears, dash_clock.two_am, 0);
    gl.Finish();
    const n = 8;
    const from = clock(init);
    for (0..n) |_| {
        film.showAt(story.sign_clears, dash_clock.two_am, 0);
        gl.Finish();
    }
    return @as(f32, @floatFromInt(clock(init) - from)) / 1e6 / n;
}

// ── 파일로 뽑는다 ──────────────────────────────────────────────────

/// 창 없는 영화. 화면을 읽어 오는 판까지.
const Offscreen = struct {
    film: film_mod.Film,
    target: pass.Target,
    rgba: []u8,
    body: []u8,

    fn open(init: std.process.Init, args: args_mod.Args, detail: *Detail) Failure!Offscreen {
        const library: ?[*:0]const u8 = std.c.getenv("TARS_RAIN_EGL");
        const lookup = try screen_egl.open(library);
        const size: renderer.Size = .{ .width = @intCast(args.size.width), .height = @intCast(args.size.height) };
        var film = try prepare(init, args, lookup, size, detail);
        _ = try light(init, &film, null);
        const pixels = @as(usize, args.size.width) * args.size.height;
        const arena = init.arena.allocator();
        return .{
            .film = film,
            .target = try .create(film.r.gl, .{ .width = size.width, .height = size.height, .format = gl_api.RGBA8 }),
            .rgba = try arena.alloc(u8, pixels * 4),
            .body = try arena.alloc(u8, pixels * 3),
        };
    }

    fn shoot(o: *Offscreen) void {
        const gl = o.film.r.gl;
        o.film.show(dash_clock.two_am, o.target.fbo);
        gl.BindFramebuffer(gl_api.FRAMEBUFFER, o.target.fbo);
        gl.PixelStorei(gl_api.PACK_ALIGNMENT, 1);
        gl.ReadPixels(0, 0, o.target.width, o.target.height, gl_api.RGBA, gl_api.UNSIGNED_BYTE, o.rgba.ptr);
    }
};

fn openOutput(io: std.Io, path: []const u8) error{OutputFailed}!std.Io.File {
    if (std.mem.eql(u8, path, "-")) return .stdout();
    return std.Io.Dir.cwd().createFile(io, path, .{}) catch return error.OutputFailed;
}

fn write(io: std.Io, file: std.Io.File, parts: []const []const u8) error{OutputFailed}!void {
    for (parts) |p| file.writeStreamingAll(io, p) catch return error.OutputFailed;
}

fn record(init: std.process.Init, args: args_mod.Args, path: []const u8, detail: *Detail) Failure!void {
    var o: Offscreen = try .open(init, args, detail);
    const file = try openOutput(init.io, path);
    var header: [128]u8 = undefined;
    try write(init.io, file, &.{picture_file.y4mHeader(&header, args.size.width, args.size.height, story.beats_per_second)});
    const last: u32 = if (args.seconds) |s| s *| story.beats_per_second else story.beats;
    const from = clock(init);
    for (0..last) |beat| {
        o.film.advance(@intCast(beat));
        o.shoot();
        picture_file.y4mBody(o.rgba, args.size.width, args.size.height, o.body);
        try write(init.io, file, &.{ picture_file.y4m_frame, o.body });
    }
    say("frames {d} in {d}ms", .{ last, (clock(init) - from) / 1_000_000 });
}

fn still(init: std.process.Init, args: args_mod.Args, seconds: f32, path: []const u8, detail: *Detail) Failure!void {
    var o: Offscreen = try .open(init, args, detail);
    o.film.advance(@intFromFloat(@round(seconds * story.beats_per_second)));
    const from = clock(init);
    o.shoot();
    say("frames 1 in {d}ms", .{(clock(init) - from) / 1_000_000});
    picture_file.ppmBody(o.rgba, args.size.width, args.size.height, o.body);
    const file = try openOutput(init.io, path);
    var header: [64]u8 = undefined;
    try write(init.io, file, &.{ picture_file.ppmHeader(&header, args.size.width, args.size.height), o.body });
}

/// glibc의 `struct tm`에서 쓰는 앞머리. 뒤는 자리만 잡는다.
const Tm = extern struct { sec: c_int, min: c_int, hour: c_int, rest: [64]u8 align(8) };
extern "c" fn time(?*c_long) c_long;
extern "c" fn localtime_r(*const c_long, *Tm) ?*Tm;

/// 이 기계의 현지 시각(init이 셸에 준 TZ를 따른다). 못 읽으면 각본의 시각.
fn wallClock() dash_clock.Reading {
    const now = time(null);
    var tm: Tm = undefined;
    const local = localtime_r(&now, &tm) orelse return dash_clock.two_am;
    return .of(@intCast(local.hour), @intCast(local.min));
}

/// 단조 시계(ns).
fn clock(init: std.process.Init) u64 {
    return @intCast(std.Io.Clock.awake.now(init.io).nanoseconds);
}
