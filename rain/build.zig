//! tars-rain-demo의 빌드. init · terminal과 따로 선다 — 셰이더와 domain이 한 벌이고 게스트의 다른 것과 나누는 코드가 없다.
//! 부르는 자리는 `terminal/prepare.sh` 끝이다(toolkit과 같다 — 체인들의 BUILD_STEPS를 늘리지 않는다).
//!
//!   `tars-rain-demo`   x86_64 glibc 동적. SDL3 · EGL은 dlopen한다(gpu 묶음). initrd의 /usr/bin에 실린다.
//!   `zig build test`   호스트 검사 — domain과 순수한 부분. GL · 창을 안 부른다.
//!   `zig build host`   개발용: 이 기계의 실행 파일(zig-out/bin/rain-host). 맥에서는 TARS_RAIN_EGL이 가리키는 ANGLE로 --still · --video.
const std = @import("std");

pub fn build(b: *std.Build) void {
    const guest = b.resolveTargetQuery(.{ .cpu_arch = .x86_64, .os_tag = .linux, .abi = .gnu, .cpu_model = .baseline });
    b.installArtifact(executable(b, "tars-rain-demo", guest));

    const host_target = b.resolveTargetQuery(.{});
    const host = b.step("host", "Build for this machine");
    host.dependOn(&b.addInstallArtifact(executable(b, "rain-host", host_target), .{}).step);

    const optimize = b.standardOptimizeOption(.{});
    const test_step = b.step("test", "Check the film's rules on this machine");
    for ([_][]const u8{ "story", "dash_clock", "water", "wiper", "glass", "motel", "pacing", "args", "gpu", "picture_file" }) |name| {
        const t = b.addTest(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("src/{s}.zig", .{name})),
                .target = host_target,
                .optimize = optimize,
            }),
        });
        test_step.dependOn(&b.addRunArtifact(t).step);
    }
}

fn executable(b: *std.Build, name: []const u8, target: std.Build.ResolvedTarget) *std.Build.Step.Compile {
    return b.addExecutable(.{
        .name = name,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = .safe,
            .single_threaded = true,
            .link_libc = true,
        }),
    });
}
