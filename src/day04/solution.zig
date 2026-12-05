const std = @import("std");
const utils = @import("utils");

fn isPatternWorking(gpa: std.mem.Allocator, pattern: []const u8, barcode: []const u8) !bool {
    const repeatedPatternCount = @divFloor(barcode.len, pattern.len);
    const partialPatternSize = barcode.len % pattern.len;

    var repeatedBarcode = try std.ArrayList(u8).initCapacity(gpa, pattern.len * repeatedPatternCount + partialPatternSize);
    repeatedBarcode.items.len = barcode.len;
    defer repeatedBarcode.deinit(gpa);

    for (0..repeatedPatternCount) |i| {
        std.mem.copyForwards(u8, repeatedBarcode.items[pattern.len * i ..], pattern);
    }
    std.mem.copyForwards(u8, repeatedBarcode.items[pattern.len * repeatedPatternCount ..], pattern[0..partialPatternSize]);

    var result = true;
    for (barcode, 0..) |barcodeChar, i| {
        const patternChar = repeatedBarcode.items[i];

        if (barcodeChar == '?') continue;
        if (patternChar == barcodeChar) continue;

        result = false;
        break;
    }

    return result;
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var sum: u64 = 0;

    var arena = std.heap.ArenaAllocator.init(gpa);
    defer arena.deinit();

    var queue = try std.ArrayList([]const u8).initCapacity(gpa, 50);
    defer queue.deinit(gpa);

    var it = utils.lines(input);
    while (it.next()) |barcode| {
        _ = arena.reset(.retain_capacity);
        const alloc = arena.allocator();
        queue.clearRetainingCapacity();

        if (barcode[0] == '?') {
            queue.appendAssumeCapacity("r");
            queue.appendAssumeCapacity("o");
            queue.appendAssumeCapacity("y");
            queue.appendAssumeCapacity("g");
            queue.appendAssumeCapacity("b");
            queue.appendAssumeCapacity("v");
        } else {
            queue.appendAssumeCapacity(barcode[0..1]);
        }

        var head: usize = 0;
        while (head < queue.items.len) {
            const pattern = queue.items[head];
            head += 1;

            if (try isPatternWorking(gpa, pattern, barcode)) {
                sum += pattern.len;
                break;
            }

            const nextCharInBarcode = barcode[pattern.len];
            if (nextCharInBarcode == '?') {
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'r'} }));
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'o'} }));
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'y'} }));
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'g'} }));
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'b'} }));
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{'v'} }));
            } else {
                try queue.append(gpa, try std.mem.concat(alloc, u8, &.{ pattern, &.{nextCharInBarcode} }));
            }
        }

        sum += 0;
    }
    return sum;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    _ = gpa;
    _ = input;
    return 0;
}

const example = utils.trim(@embedFile("example.txt"));
const example_part1: u64 = 16;
const example_part2: ?u64 = null;

test "part1 exemple" {
    try std.testing.expectEqual(example_part1, try part1(std.testing.allocator, example));
}

test "part2 exemple" {
    const expected = example_part2 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected, try part2(std.testing.allocator, example));
}
