//! 그리기 한 단계 — 셰이더 하나와 그것이 받는 값의 짝. 받는 값은 Zig struct이고 필드 이름이 곧 uniform 이름이라,
//! 단계가 무엇에 기대는지가 부르는 자리에 다 적힌다.
const std = @import("std");
const gl_api = @import("gl.zig");
const Gl = gl_api.Gl;

pub const Texture = struct { id: u32 };

/// 그릴 판. 붙은 텍스처와 함께 산다.
pub const Target = struct {
    fbo: u32 = 0,
    textures: [2]Texture = .{ .{ .id = 0 }, .{ .id = 0 } },
    width: i32,
    height: i32,

    pub const Shape = struct { width: i32, height: i32, format: u32, attachments: u8 = 1, mips: bool = false };

    pub fn create(gl: Gl, shape: Shape) error{TargetRefused}!Target {
        var t: Target = .{ .width = shape.width, .height = shape.height };
        gl.GenFramebuffers(1, @ptrCast(&t.fbo));
        gl.BindFramebuffer(gl_api.FRAMEBUFFER, t.fbo);
        const levels: i32 = if (shape.mips) std.math.log2_int(u32, @intCast(@max(shape.width, shape.height))) + 1 else 1;
        var buffers: [2]u32 = undefined;
        for (0..shape.attachments) |i| {
            gl.GenTextures(1, @ptrCast(&t.textures[i].id));
            gl.BindTexture(gl_api.TEXTURE_2D, t.textures[i].id);
            gl.TexStorage2D(gl_api.TEXTURE_2D, levels, shape.format, shape.width, shape.height);
            gl.TexParameteri(gl_api.TEXTURE_2D, gl_api.TEXTURE_MIN_FILTER, if (shape.mips) gl_api.LINEAR_MIPMAP_LINEAR else gl_api.LINEAR);
            gl.TexParameteri(gl_api.TEXTURE_2D, gl_api.TEXTURE_MAG_FILTER, gl_api.LINEAR);
            gl.TexParameteri(gl_api.TEXTURE_2D, gl_api.TEXTURE_WRAP_S, gl_api.CLAMP_TO_EDGE);
            gl.TexParameteri(gl_api.TEXTURE_2D, gl_api.TEXTURE_WRAP_T, gl_api.CLAMP_TO_EDGE);
            buffers[i] = gl_api.COLOR_ATTACHMENT0 + @as(u32, @intCast(i));
            gl.FramebufferTexture2D(gl_api.FRAMEBUFFER, buffers[i], gl_api.TEXTURE_2D, t.textures[i].id, 0);
        }
        gl.DrawBuffers(shape.attachments, &buffers);
        if (gl.CheckFramebufferStatus(gl_api.FRAMEBUFFER) != gl_api.FRAMEBUFFER_COMPLETE) return error.TargetRefused;
        gl.ClearColor(0, 0, 0, 0);
        gl.Clear(gl_api.COLOR_BUFFER_BIT);
        return t;
    }

    pub fn destroy(t: *Target, gl: Gl) void {
        gl.DeleteFramebuffers(1, @ptrCast(&t.fbo));
        for (t.textures) |x| if (x.id != 0) gl.DeleteTextures(1, @ptrCast(&x.id));
        t.* = undefined;
    }

    pub fn bind(t: Target, gl: Gl) void {
        gl.BindFramebuffer(gl_api.FRAMEBUFFER, t.fbo);
        gl.Viewport(0, 0, t.width, t.height);
    }

    pub fn clear(t: Target, gl: Gl) void {
        t.bind(gl);
        gl.Clear(gl_api.COLOR_BUFFER_BIT);
    }

    pub fn makeMips(t: Target, gl: Gl) void {
        for (t.textures) |x| if (x.id != 0) {
            gl.BindTexture(gl_api.TEXTURE_2D, x.id);
            gl.GenerateMipmap(gl_api.TEXTURE_2D);
        };
    }

    pub fn texel(t: Target) [2]f32 {
        return .{ 1 / @as(f32, @floatFromInt(t.width)), 1 / @as(f32, @floatFromInt(t.height)) };
    }
};

/// 셰이더가 거절됐을 때 드라이버의 말을 담아 돌려줄 자리. 찍는 것은 부른 쪽이 한다.
pub const Complaint = struct {
    buffer: [2048]u8 = undefined,
    len: usize = 0,

    pub fn text(c: *const Complaint) []const u8 {
        return c.buffer[0..c.len];
    }
};

pub const Source = struct { name: []const u8, text: []const u8 };

pub fn Pass(comptime Uniforms: type) type {
    const names = @typeInfo(Uniforms).@"struct".field_names;
    return struct {
        program: u32,
        at: [names.len]i32,
        const Self = @This();

        /// `prelude`는 domain에서 만든 상수들이고 두 셰이더의 머리에 함께 붙는다.
        pub fn create(gl: Gl, prelude: []const u8, vertex: Source, fragment: Source, complaint: *Complaint) error{ShaderRejected}!Self {
            const program = gl.CreateProgram();
            for ([_]struct { u32, Source }{ .{ gl_api.VERTEX_SHADER, vertex }, .{ gl_api.FRAGMENT_SHADER, fragment } }) |stage| {
                const shader = gl.CreateShader(stage[0]);
                const parts = [_][]const u8{ prelude, stage[1].text };
                var pointers: [parts.len][*]const u8 = undefined;
                var lengths: [parts.len]i32 = undefined;
                for (parts, 0..) |p, i| {
                    pointers[i] = p.ptr;
                    lengths[i] = @intCast(p.len);
                }
                gl.ShaderSource(shader, parts.len, &pointers, &lengths);
                gl.CompileShader(shader);
                var ok: i32 = 0;
                gl.GetShaderiv(shader, gl_api.COMPILE_STATUS, &ok);
                if (ok == 0) {
                    const head = std.fmt.bufPrint(&complaint.buffer, "{s}: ", .{stage[1].name}) catch unreachable;
                    var n: i32 = 0;
                    gl.GetShaderInfoLog(shader, @intCast(complaint.buffer.len - head.len), &n, complaint.buffer[head.len..].ptr);
                    complaint.len = head.len + @as(usize, @intCast(n));
                    return error.ShaderRejected;
                }
                gl.AttachShader(program, shader);
                gl.DeleteShader(shader);
            }
            gl.LinkProgram(program);
            var ok: i32 = 0;
            gl.GetProgramiv(program, gl_api.LINK_STATUS, &ok);
            if (ok == 0) {
                var n: i32 = 0;
                gl.GetProgramInfoLog(program, complaint.buffer.len, &n, &complaint.buffer);
                complaint.len = @intCast(n);
                return error.ShaderRejected;
            }
            var self: Self = .{ .program = program, .at = undefined };
            inline for (names, 0..) |name, i| self.at[i] = gl.GetUniformLocation(program, "u_" ++ name);
            return self;
        }

        pub fn use(self: Self, gl: Gl, uniforms: Uniforms) void {
            gl.UseProgram(self.program);
            var unit: u32 = 0;
            inline for (names, 0..) |name, i| {
                const value = @field(uniforms, name);
                switch (@TypeOf(value)) {
                    f32 => gl.Uniform1f(self.at[i], value),
                    [2]f32 => gl.Uniform2f(self.at[i], value[0], value[1]),
                    Texture => {
                        gl.ActiveTexture(gl_api.TEXTURE0 + unit);
                        gl.BindTexture(gl_api.TEXTURE_2D, value.id);
                        gl.Uniform1i(self.at[i], @intCast(unit));
                        unit += 1;
                    },
                    else => @compileError("uniform type"),
                }
            }
            gl.ActiveTexture(gl_api.TEXTURE0);
        }

        /// 화면 전체를 한 번.
        pub fn fill(self: Self, gl: Gl, target: Target, uniforms: Uniforms) void {
            target.bind(gl);
            self.use(gl, uniforms);
            gl.DrawArrays(gl_api.TRIANGLES, 0, 3);
        }
    };
}
