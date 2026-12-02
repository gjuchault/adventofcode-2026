const std = @import("std");
const utils = @import("utils");

const CountMap = std.AutoHashMap(u64, u64);
const Entry = struct { key: u64, value: u64 };

fn countNumbers(gpa: std.mem.Allocator, input: []const u8) !CountMap {
    var map: CountMap = .init(gpa);
    errdefer map.deinit();

    var it = utils.lines(input);
    while (it.next()) |line| {
        const num = try std.fmt.parseInt(u64, line, 10);
        const entry = try map.getOrPutValue(num, 0);
        entry.value_ptr.* += 1;
    }

    return map;
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var map = try countNumbers(gpa, input);
    defer map.deinit();

    var top3: [3]Entry = @splat(.{ .key = 0, .value = 0 });
    var values = map.iterator();
    while (values.next()) |kv| {
        const entry: Entry = .{ .key = kv.key_ptr.*, .value = kv.value_ptr.* };

        if (entry.value > top3[0].value) {
            top3[2] = top3[1];
            top3[1] = top3[0];
            top3[0] = entry;
        } else if (entry.value > top3[1].value) {
            top3[2] = top3[1];
            top3[1] = entry;
        } else if (entry.value > top3[2].value) {
            top3[2] = entry;
        }
    }

    return top3[0].key * top3[1].key * top3[2].key;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var map = try countNumbers(gpa, input);
    defer map.deinit();

    var top3: [3]Entry = @splat(.{ .key = 0, .value = std.math.maxInt(u64) });
    var values = map.iterator();
    while (values.next()) |kv| {
        const entry: Entry = .{ .key = kv.key_ptr.*, .value = kv.value_ptr.* };

        if (entry.value < top3[0].value) {
            top3[2] = top3[1];
            top3[1] = top3[0];
            top3[0] = entry;
        } else if (entry.value < top3[1].value) {
            top3[2] = top3[1];
            top3[1] = entry;
        } else if (entry.value < top3[2].value) {
            top3[2] = entry;
        }
    }

    return top3[0].key * top3[1].key * top3[2].key;
}

const example = utils.trim(@embedFile("example.txt"));

test "part1 exemple" {
    try std.testing.expectEqual(186276, try part1(std.testing.allocator, example));
}

test "part2 exemple" {
    try std.testing.expectEqual(193050, try part2(std.testing.allocator, example));
}
