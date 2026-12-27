//! 화면 없는 GL — 영상 파일을 뽑는 자리. EGL의 surfaceless 플랫폼(Mesa)이 있으면 그것을, 없으면 기본 display를 쓴다.
const std = @import("std");
const builtin = @import("builtin");
const gl_api = @import("gl.zig");

pub const Error = error{ NoEgl, NoDisplay, NoContext };

const Egl = struct {
    GetPlatformDisplay: *const fn (u32, ?*anyopaque, ?[*]const isize) callconv(.c) ?*anyopaque,
    GetDisplay: *const fn (?*anyopaque) callconv(.c) ?*anyopaque,
    Initialize: *const fn (*anyopaque, ?*i32, ?*i32) callconv(.c) u32,
    BindAPI: *const fn (u32) callconv(.c) u32,
    ChooseConfig: *const fn (*anyopaque, [*]const i32, *?*anyopaque, i32, *i32) callconv(.c) u32,
    CreateContext: *const fn (*anyopaque, ?*anyopaque, ?*anyopaque, [*]const i32) callconv(.c) ?*anyopaque,
    CreatePbufferSurface: *const fn (*anyopaque, ?*anyopaque, [*]const i32) callconv(.c) ?*anyopaque,
    MakeCurrent: *const fn (*anyopaque, ?*anyopaque, ?*anyopaque, ?*anyopaque) callconv(.c) u32,
    GetProcAddress: gl_api.Lookup,
};

const PLATFORM_SURFACELESS = 0x31DD;
const OPENGL_ES_API = 0x30A0;
const NONE = 0x3038;

/// 문맥을 만들어 지금 것으로 삼고, GL 이름 찾기를 돌려준다. 프로세스가 끝날 때까지 산다.
/// `library`는 개발용이다 — 맥에서 ANGLE의 libEGL.dylib를 가리킨다.
pub fn open(library: ?[*:0]const u8) Error!gl_api.Lookup {
    const handle = std.c.dlopen(library orelse "libEGL.so.1", .{ .NOW = true }) orelse return error.NoEgl;
    var egl: Egl = undefined;
    inline for (@typeInfo(Egl).@"struct".field_names) |name| {
        @field(egl, name) = @ptrCast(@alignCast(std.c.dlsym(handle, "egl" ++ name) orelse return error.NoEgl));
    }
    const display = connect(egl) orelse return error.NoDisplay;
    _ = egl.BindAPI(OPENGL_ES_API);
    const SURFACE_TYPE = 0x3033;
    const PBUFFER_BIT = 0x0001;
    const RENDERABLE_TYPE = 0x3040;
    const OPENGL_ES3_BIT = 0x0040;
    var config: ?*anyopaque = null;
    var count: i32 = 0;
    if (egl.ChooseConfig(display, &.{ SURFACE_TYPE, PBUFFER_BIT, RENDERABLE_TYPE, OPENGL_ES3_BIT, NONE }, &config, 1, &count) == 0 or count == 0) return error.NoContext;
    const CONTEXT_MAJOR_VERSION = 0x3098;
    const context = egl.CreateContext(display, config, null, &.{ CONTEXT_MAJOR_VERSION, 3, NONE }) orelse return error.NoContext;
    const WIDTH = 0x3057;
    const HEIGHT = 0x3056;
    const surface = egl.CreatePbufferSurface(display, config, &.{ WIDTH, 16, HEIGHT, 16, NONE }) orelse return error.NoContext;
    if (egl.MakeCurrent(display, surface, surface, context) == 0) return error.NoContext;
    return egl.GetProcAddress;
}

fn connect(egl: Egl) ?*anyopaque {
    if (egl.GetPlatformDisplay(PLATFORM_SURFACELESS, null, null)) |d| if (egl.Initialize(d, null, null) != 0) return d;
    if (egl.GetDisplay(null)) |d| if (egl.Initialize(d, null, null) != 0) return d;
    return null;
}
