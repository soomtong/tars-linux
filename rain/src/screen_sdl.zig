//! SDL3의 창과 GLES 문맥 — TARS에서는 KMSDRM(tars-fullscreen 아래, 화면 가득)이나 Wayland 창(셸에서 그냥)이다.
//! `libSDL3.so.0`은 gpu 묶음에 있다. 링크하지 않고 dlopen한다 — 묶음이 없을 때 그 이유를 말하려는 것이다(init/src/gpu_demo.zig와
//! 같은 길). 상수는 gpu_demo.zig의 것과, GL 쪽은 SDL_video.h의 `SDL_GLAttr` 차례다(3.4.22 헤더로 대조 — SDL3은 3.x 안에서 ABI를 지킨다).
const std = @import("std");
const gl_api = @import("gl.zig");

pub const Error = error{
    /// libSDL3.so.0이 없다 — gpu 묶음이 얹히지 않았다.
    NoSdl,
    /// 화면을 못 열었다(양보 없이 띄웠거나 /dev/dri가 없다).
    NoVideo,
    NoWindow,
    /// 이 GPU · 드라이버가 OpenGL ES 3.0 문맥을 안 준다.
    NoContext,
};

const INIT_VIDEO: u32 = 0x20;
const WINDOW_FULLSCREEN: u64 = 0x1;
const WINDOW_OPENGL: u64 = 0x2;
const EVENT_QUIT: u32 = 0x100;
const EVENT_KEY_DOWN: u32 = 0x300;
const KEY_ESCAPE: u32 = 0x1b;
// SDL_GLAttr
const GL_DOUBLEBUFFER = 5;
const GL_CONTEXT_MAJOR_VERSION = 17;
const GL_CONTEXT_MINOR_VERSION = 18;
const GL_CONTEXT_PROFILE_MASK = 20;
const GL_CONTEXT_PROFILE_ES = 0x4;

const Event = extern union {
    type: u32,
    key: extern struct {
        type: u32,
        reserved: u32,
        timestamp: u64,
        window_id: u32,
        which: u32,
        scancode: u32,
        key: u32,
        mod: u16,
        raw: u16,
        down: bool,
        repeat: bool,
    },
    padding: [128]u8,
};

const DisplayMode = extern struct {
    display_id: u32,
    format: u32,
    w: c_int,
    h: c_int,
    pixel_density: f32,
    refresh_rate: f32,
    refresh_rate_numerator: c_int,
    refresh_rate_denominator: c_int,
    internal: ?*anyopaque,
};

const Sdl = struct {
    GetError: *const fn () callconv(.c) [*:0]const u8,
    Init: *const fn (u32) callconv(.c) bool,
    Quit: *const fn () callconv(.c) void,
    GetCurrentVideoDriver: *const fn () callconv(.c) ?[*:0]const u8,
    GetPrimaryDisplay: *const fn () callconv(.c) u32,
    GetCurrentDisplayMode: *const fn (u32) callconv(.c) ?*const DisplayMode,
    CreateWindow: *const fn ([*:0]const u8, c_int, c_int, u64) callconv(.c) ?*anyopaque,
    GetWindowSizeInPixels: *const fn (*anyopaque, *c_int, *c_int) callconv(.c) bool,
    GL_SetAttribute: *const fn (c_int, c_int) callconv(.c) bool,
    GL_CreateContext: *const fn (*anyopaque) callconv(.c) ?*anyopaque,
    GL_SetSwapInterval: *const fn (c_int) callconv(.c) bool,
    GL_SwapWindow: *const fn (*anyopaque) callconv(.c) bool,
    GL_GetProcAddress: gl_api.Lookup,
    PollEvent: *const fn (*Event) callconv(.c) bool,
    HideCursor: *const fn () callconv(.c) bool,
};

pub const Asked = enum { nothing, esc, quit };

pub const Screen = struct {
    sdl: Sdl,
    window: *anyopaque = undefined,
    width: i32 = 0,
    height: i32 = 0,

    /// 라이브러리만 연다 — 뒤의 `open`이 실패해도 `reason`을 물을 수 있게 나눴다.
    pub fn find() Error!Screen {
        const handle = std.c.dlopen("libSDL3.so.0", .{ .NOW = true }) orelse return error.NoSdl;
        var sdl: Sdl = undefined;
        inline for (@typeInfo(Sdl).@"struct".field_names) |name| {
            @field(sdl, name) = @ptrCast(@alignCast(std.c.dlsym(handle, "SDL_" ++ name) orelse return error.NoSdl));
        }
        return .{ .sdl = sdl };
    }

    /// `window`가 null이면 화면 가득.
    pub fn open(s: *Screen, window: ?[2]u32) Error!void {
        const sdl = s.sdl;
        if (!sdl.Init(INIT_VIDEO)) return error.NoVideo;
        _ = sdl.GL_SetAttribute(GL_CONTEXT_PROFILE_MASK, GL_CONTEXT_PROFILE_ES);
        _ = sdl.GL_SetAttribute(GL_CONTEXT_MAJOR_VERSION, 3);
        _ = sdl.GL_SetAttribute(GL_CONTEXT_MINOR_VERSION, 0);
        _ = sdl.GL_SetAttribute(GL_DOUBLEBUFFER, 1);
        if (window) |wh| {
            s.window = sdl.CreateWindow("tars-rain-demo", @intCast(wh[0]), @intCast(wh[1]), WINDOW_OPENGL) orelse return error.NoWindow;
        } else {
            const mode = sdl.GetCurrentDisplayMode(sdl.GetPrimaryDisplay()) orelse return error.NoVideo;
            s.window = sdl.CreateWindow("tars-rain-demo", mode.w, mode.h, WINDOW_OPENGL | WINDOW_FULLSCREEN) orelse return error.NoWindow;
            _ = sdl.HideCursor();
        }
        _ = sdl.GL_CreateContext(s.window) orelse return error.NoContext;
        _ = sdl.GL_SetSwapInterval(1);
        if (!sdl.GetWindowSizeInPixels(s.window, &s.width, &s.height)) return error.NoWindow;
    }

    pub fn reason(s: Screen) []const u8 {
        return std.mem.span(s.sdl.GetError());
    }

    pub fn driver(s: Screen) []const u8 {
        return if (s.sdl.GetCurrentVideoDriver()) |d| std.mem.span(d) else "?";
    }

    pub fn present(s: Screen) void {
        _ = s.sdl.GL_SwapWindow(s.window);
    }

    /// 쌓인 이벤트를 비우고, 끝내라는 말이 있었는지 답한다. SDL은 SIGTERM을 QUIT으로 바꾼다.
    pub fn asked(s: Screen) Asked {
        var ev: Event = undefined;
        var answer: Asked = .nothing;
        while (s.sdl.PollEvent(&ev)) {
            if (ev.type == EVENT_QUIT) answer = .quit;
            if (ev.type == EVENT_KEY_DOWN and ev.key.key == KEY_ESCAPE) answer = .esc;
        }
        return answer;
    }

    pub fn close(s: Screen) void {
        s.sdl.Quit();
    }
};
