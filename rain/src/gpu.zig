//! 이 데모가 GPU에 바라는 것. 화면이 어떻게 열렸든 렌더러를 만들기 전에 여기서 한 번 묻고, 모자라면 무엇이 모자란지 답한다.
const std = @import("std");
const gl_api = @import("gl.zig");

pub const Refusal = error{
    /// CPU로 그리는 드라이버다(llvmpipe · softpipe · swrast). 돌기는 하지만 20초의 영상이 되지 않는다.
    SoftwareRenderer,
    /// OpenGL ES 3.0보다 낮다.
    TooOld,
    /// 부동소수점 판에 그리지 못한다(EXT_color_buffer_float).
    NoFloatTargets,
    /// 물 지도(2048)를 담지 못한다.
    TexturesTooSmall,
};

/// 드라이버가 말한 사실. GL을 부르지 않고 판정할 수 있게 값으로 둔다.
pub const Facts = struct {
    renderer: []const u8,
    version: []const u8,
    float_targets: bool,
    max_texture: i32,

    pub fn ask(gl: gl_api.Gl) Facts {
        var max: i32 = 0;
        gl.GetIntegerv(gl_api.MAX_TEXTURE_SIZE, &max);
        return .{
            .renderer = gl.string(gl_api.RENDERER),
            .version = gl.string(gl_api.VERSION),
            .float_targets = gl.has("GL_EXT_color_buffer_float"),
            .max_texture = max,
        };
    }

    pub fn software(f: Facts) bool {
        for ([_][]const u8{ "llvmpipe", "softpipe", "swrast", "SwiftShader", "Software" }) |name| {
            if (std.mem.find(u8, f.renderer, name) != null) return true;
        }
        return false;
    }

    /// `software_is_fine`은 게이트(QEMU에는 GPU가 없다)와 영상 파일로 뽑을 때만 참이다.
    pub fn check(f: Facts, software_is_fine: bool) Refusal!void {
        if (!std.mem.startsWith(u8, f.version, "OpenGL ES 3")) return error.TooOld;
        if (!f.float_targets) return error.NoFloatTargets;
        if (f.max_texture < 4096) return error.TexturesTooSmall;
        if (f.software() and !software_is_fine) return error.SoftwareRenderer;
    }
};

const uhd630: Facts = .{
    .renderer = "Mesa Intel(R) UHD Graphics 630 (CML GT2)",
    .version = "OpenGL ES 3.2 Mesa 25.0.7",
    .float_targets = true,
    .max_texture = 16384,
};

test "an Intel UHD 630 on Mesa is accepted" {
    try uhd630.check(false);
}

test "each missing piece is refused by its own name" {
    var f = uhd630;
    f.renderer = "llvmpipe (LLVM 19.1.7, 256 bits)";
    try std.testing.expectError(error.SoftwareRenderer, f.check(false));
    try f.check(true);
    f = uhd630;
    f.version = "OpenGL ES 2.0 Mesa 25.0.7";
    try std.testing.expectError(error.TooOld, f.check(true));
    f = uhd630;
    f.float_targets = false;
    try std.testing.expectError(error.NoFloatTargets, f.check(true));
}
