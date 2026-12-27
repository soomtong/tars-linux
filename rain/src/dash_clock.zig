//! 계기판 시계가 보이는 시각. 열두 시간제이고 앞에 AM · PM이 붙는다.
const std = @import("std");

pub const Reading = struct {
    pm: bool,
    /// 1..12
    hour: u8,
    minute: u8,

    /// 스물네 시간제의 시 · 분에서.
    pub fn of(hour24: u8, minute: u8) Reading {
        std.debug.assert(hour24 < 24 and minute < 60);
        return .{ .pm = hour24 >= 12, .hour = if (hour24 % 12 == 0) 12 else hour24 % 12, .minute = minute };
    }

    /// 표시판의 네 숫자를 이은 수. AM 02:00이면 200.
    pub fn digits(r: Reading) u16 {
        return @as(u16, r.hour) * 100 + r.minute;
    }
};

/// 각본의 시각. 파일로 뽑는 영상은 언제 뽑아도 이것이다.
pub const two_am: Reading = .of(2, 0);

test "midnight and noon are twelve" {
    try std.testing.expectEqual(Reading{ .pm = false, .hour = 12, .minute = 5 }, Reading.of(0, 5));
    try std.testing.expectEqual(Reading{ .pm = true, .hour = 12, .minute = 0 }, Reading.of(12, 0));
    try std.testing.expectEqual(Reading{ .pm = true, .hour = 11, .minute = 59 }, Reading.of(23, 59));
    try std.testing.expectEqual(@as(u16, 200), two_am.digits());
}
