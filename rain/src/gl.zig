//! OpenGL ES 3.0 가운데 이 렌더러가 쓰는 것만. 링크하지 않고 화면 쪽(SDL · EGL)이 준 이름 찾기로 채운다.
//! 숫자는 Khronos의 GLES3/gl3.h에서 옮겼다.
const std = @import("std");

pub const Lookup = *const fn ([*:0]const u8) callconv(.c) ?*const anyopaque;

pub const TRIANGLES = 0x0004;
pub const TRIANGLE_STRIP = 0x0005;
pub const ONE = 1;
pub const FUNC_ADD = 0x8006;
pub const MAX = 0x8008;
pub const BLEND = 0x0BE2;
pub const DITHER = 0x0BD0;
pub const FLOAT = 0x1406;
pub const HALF_FLOAT = 0x140B;
pub const UNSIGNED_BYTE = 0x1401;
pub const RED = 0x1903;
pub const RG = 0x8227;
pub const RGB = 0x1907;
pub const RGBA = 0x1908;
pub const R16F = 0x822D;
pub const RG16F = 0x822F;
pub const RGBA16F = 0x881A;
pub const R11F_G11F_B10F = 0x8C3A;
pub const RGBA8 = 0x8058;
pub const VENDOR = 0x1F00;
pub const RENDERER = 0x1F01;
pub const VERSION = 0x1F02;
pub const EXTENSIONS = 0x1F03;
pub const NUM_EXTENSIONS = 0x821D;
pub const MAX_TEXTURE_SIZE = 0x0D33;
pub const TEXTURE_2D = 0x0DE1;
pub const TEXTURE0 = 0x84C0;
pub const TEXTURE_MAG_FILTER = 0x2800;
pub const TEXTURE_MIN_FILTER = 0x2801;
pub const TEXTURE_WRAP_S = 0x2802;
pub const TEXTURE_WRAP_T = 0x2803;
pub const LINEAR = 0x2601;
pub const LINEAR_MIPMAP_LINEAR = 0x2703;
pub const CLAMP_TO_EDGE = 0x812F;
pub const FRAMEBUFFER = 0x8D40;
pub const COLOR_ATTACHMENT0 = 0x8CE0;
pub const FRAMEBUFFER_COMPLETE = 0x8CD5;
pub const COLOR_BUFFER_BIT = 0x4000;
pub const ARRAY_BUFFER = 0x8892;
pub const STREAM_DRAW = 0x88E0;
pub const FRAGMENT_SHADER = 0x8B30;
pub const VERTEX_SHADER = 0x8B31;
pub const COMPILE_STATUS = 0x8B81;
pub const LINK_STATUS = 0x8B82;
pub const PACK_ALIGNMENT = 0x0D05;

const c = std.builtin.CallingConvention.c;

/// 필드 이름이 곧 심볼 이름이다(`gl` 뒤).
pub const Gl = struct {
    ActiveTexture: *const fn (u32) callconv(c) void,
    AttachShader: *const fn (u32, u32) callconv(c) void,
    BindBuffer: *const fn (u32, u32) callconv(c) void,
    BindFramebuffer: *const fn (u32, u32) callconv(c) void,
    BindTexture: *const fn (u32, u32) callconv(c) void,
    BindVertexArray: *const fn (u32) callconv(c) void,
    BlendEquation: *const fn (u32) callconv(c) void,
    BlendFunc: *const fn (u32, u32) callconv(c) void,
    BufferData: *const fn (u32, isize, ?*const anyopaque, u32) callconv(c) void,
    CheckFramebufferStatus: *const fn (u32) callconv(c) u32,
    Clear: *const fn (u32) callconv(c) void,
    ClearColor: *const fn (f32, f32, f32, f32) callconv(c) void,
    CompileShader: *const fn (u32) callconv(c) void,
    CreateProgram: *const fn () callconv(c) u32,
    CreateShader: *const fn (u32) callconv(c) u32,
    DeleteFramebuffers: *const fn (i32, [*]const u32) callconv(c) void,
    DeleteShader: *const fn (u32) callconv(c) void,
    DeleteTextures: *const fn (i32, [*]const u32) callconv(c) void,
    Disable: *const fn (u32) callconv(c) void,
    DrawArrays: *const fn (u32, i32, i32) callconv(c) void,
    DrawArraysInstanced: *const fn (u32, i32, i32, i32) callconv(c) void,
    DrawBuffers: *const fn (i32, [*]const u32) callconv(c) void,
    Enable: *const fn (u32) callconv(c) void,
    EnableVertexAttribArray: *const fn (u32) callconv(c) void,
    Finish: *const fn () callconv(c) void,
    Flush: *const fn () callconv(c) void,
    FramebufferTexture2D: *const fn (u32, u32, u32, u32, i32) callconv(c) void,
    GenBuffers: *const fn (i32, [*]u32) callconv(c) void,
    GenFramebuffers: *const fn (i32, [*]u32) callconv(c) void,
    GenTextures: *const fn (i32, [*]u32) callconv(c) void,
    GenVertexArrays: *const fn (i32, [*]u32) callconv(c) void,
    GenerateMipmap: *const fn (u32) callconv(c) void,
    GetIntegerv: *const fn (u32, *i32) callconv(c) void,
    GetProgramInfoLog: *const fn (u32, i32, ?*i32, [*]u8) callconv(c) void,
    GetProgramiv: *const fn (u32, u32, *i32) callconv(c) void,
    GetShaderInfoLog: *const fn (u32, i32, ?*i32, [*]u8) callconv(c) void,
    GetShaderiv: *const fn (u32, u32, *i32) callconv(c) void,
    GetString: *const fn (u32) callconv(c) ?[*:0]const u8,
    GetStringi: *const fn (u32, u32) callconv(c) ?[*:0]const u8,
    GetUniformLocation: *const fn (u32, [*:0]const u8) callconv(c) i32,
    LinkProgram: *const fn (u32) callconv(c) void,
    PixelStorei: *const fn (u32, i32) callconv(c) void,
    ReadPixels: *const fn (i32, i32, i32, i32, u32, u32, [*]u8) callconv(c) void,
    ShaderSource: *const fn (u32, i32, [*]const [*]const u8, [*]const i32) callconv(c) void,
    TexParameteri: *const fn (u32, u32, i32) callconv(c) void,
    TexStorage2D: *const fn (u32, i32, u32, i32, i32) callconv(c) void,
    Uniform1f: *const fn (i32, f32) callconv(c) void,
    Uniform1i: *const fn (i32, i32) callconv(c) void,
    Uniform2f: *const fn (i32, f32, f32) callconv(c) void,
    UseProgram: *const fn (u32) callconv(c) void,
    VertexAttribDivisor: *const fn (u32, u32) callconv(c) void,
    VertexAttribPointer: *const fn (u32, i32, u32, u8, i32, usize) callconv(c) void,
    Viewport: *const fn (i32, i32, i32, i32) callconv(c) void,

    pub fn load(lookup: Lookup) error{MissingFunction}!Gl {
        var gl: Gl = undefined;
        inline for (@typeInfo(Gl).@"struct".field_names) |name| {
            @field(gl, name) = @ptrCast(@alignCast(lookup("gl" ++ name) orelse return error.MissingFunction));
        }
        return gl;
    }

    pub fn string(gl: Gl, name: u32) []const u8 {
        return if (gl.GetString(name)) |s| std.mem.span(s) else "?";
    }

    pub fn has(gl: Gl, extension: []const u8) bool {
        var n: i32 = 0;
        gl.GetIntegerv(NUM_EXTENSIONS, &n);
        for (0..@intCast(@max(n, 0))) |i| {
            const s = gl.GetStringi(EXTENSIONS, @intCast(i)) orelse continue;
            if (std.mem.eql(u8, std.mem.span(s), extension)) return true;
        }
        return false;
    }
};
