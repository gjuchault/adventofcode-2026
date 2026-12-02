const std = @import("std");
const utils = @import("utils");

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var map = std.AutoHashMap(u64, u64).init(gpa);
    defer map.deinit();

    var it = utils.lines(input);
    while (it.next()) |line| {
        const num = try std.fmt.parseInt(u64, line, 10);
        const curr = map.get(num) orelse 0;
        try map.put(num, curr + 1);
    }

    var top3Key: [3]u64 = .{ 0, 0, 0 };
    var top3Value: [3]u64 = .{ 0, 0, 0 };
    var values = map.iterator();
    while (values.next()) |kv| {
        const key = kv.key_ptr.*;
        const value = kv.value_ptr.*;

        if (value > top3Value[0]) {
            top3Value[2] = top3Value[1];
            top3Value[1] = top3Value[0];
            top3Value[0] = value;

            top3Key[2] = top3Key[1];
            top3Key[1] = top3Key[0];
            top3Key[0] = key;
        } else if (value > top3Value[1]) {
            top3Value[2] = top3Value[1];
            top3Value[1] = value;

            top3Key[2] = top3Key[1];
            top3Key[1] = key;
        } else if (value > top3Value[2]) {
            top3Value[2] = value;
            top3Key[2] = key;
        }
    }

    return top3Key[0] * top3Key[1] * top3Key[2];
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var map = std.AutoHashMap(u64, u64).init(gpa);
    defer map.deinit();

    var it = utils.lines(input);
    var max: u64 = 0;
    while (it.next()) |line| {
        const num = try std.fmt.parseInt(u64, line, 10);

        max = if (num > max) num else max;

        const curr = map.get(num) orelse 0;
        try map.put(num, curr + 1);
    }

    var top3Key: [3]u64 = .{ max, max, max };
    var top3Value: [3]u64 = .{ max, max, max };
    var values = map.iterator();
    while (values.next()) |kv| {
        const key = kv.key_ptr.*;
        const value = kv.value_ptr.*;

        if (value < top3Value[0]) {
            top3Value[2] = top3Value[1];
            top3Value[1] = top3Value[0];
            top3Value[0] = value;

            top3Key[2] = top3Key[1];
            top3Key[1] = top3Key[0];
            top3Key[0] = key;
        } else if (value < top3Value[1]) {
            top3Value[2] = top3Value[1];
            top3Value[1] = value;

            top3Key[2] = top3Key[1];
            top3Key[1] = key;
        } else if (value < top3Value[2]) {
            top3Value[2] = value;
            top3Key[2] = key;
        }
    }

    return top3Key[0] * top3Key[1] * top3Key[2];
}

// Mets les réponses attendues de l'exemple ici (null = test ignoré).
const example = utils.trim(@embedFile("example.txt"));
const example_part1: ?u64 = 186276;
const example_part2: ?u64 = 193050;

test "part1 exemple" {
    const expected = example_part1 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected, try part1(std.testing.allocator, example));
}

test "part2 exemple" {
    const expected = example_part2 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected, try part2(std.testing.allocator, example));
}
