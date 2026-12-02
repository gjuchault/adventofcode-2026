const std = @import("std");
const utils = @import("utils");

const Color = enum { Red, Orange, Yellow, Green, Blue, Violet };

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var charToColor = std.AutoHashMap(u8, Color).init(gpa);
    defer charToColor.deinit();
    try charToColor.put('r', Color.Red);
    try charToColor.put('o', Color.Orange);
    try charToColor.put('y', Color.Yellow);
    try charToColor.put('g', Color.Green);
    try charToColor.put('b', Color.Blue);
    try charToColor.put('v', Color.Violet);

    var charToIndex = std.AutoHashMap(Color, u64).init(gpa);
    defer charToIndex.deinit();
    try charToIndex.put(Color.Red, 1);
    try charToIndex.put(Color.Orange, 2);
    try charToIndex.put(Color.Yellow, 3);
    try charToIndex.put(Color.Green, 4);
    try charToIndex.put(Color.Blue, 5);
    try charToIndex.put(Color.Violet, 6);

    var sum: u64 = 0;

    var currentColor = Color.Red;

    for (input) |char| {
        const targetColor = charToColor.get(char).?;

        const currentColorInt = charToIndex.get(currentColor).?;
        const targetColorInt = charToIndex.get(targetColor).?;

        // std.debug.print("char: {c}, sum: {d}, curr: {any}\n", .{ char, sum, currentColor });
        // std.debug.print("  targetColor: {any}, currentColorInt: {d}, targetColorInt: {d}\n", .{ targetColor, currentColorInt, targetColorInt });

        if (targetColorInt == currentColorInt) {
            // std.debug.print("  add: 6\n", .{});
            sum += 6;
        } else if (targetColorInt > currentColorInt) {
            // std.debug.print("  add: {d}\n", .{targetColorInt - currentColorInt});
            sum += targetColorInt - currentColorInt;
        } else if (targetColorInt < currentColorInt) {
            // std.debug.print("  add: {d}\n", .{6 - currentColorInt + targetColorInt});
            sum += 6 - currentColorInt + targetColorInt;
        }

        currentColor = targetColor;
    }

    return sum;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    _ = gpa;
    _ = input;
    return 0;
}

// Mets les réponses attendues de l'exemple ici (null = test ignoré).
const example = utils.trim(@embedFile("example.txt"));
const example2 = utils.trim(@embedFile("example2.txt"));
const example3 = utils.trim(@embedFile("example3.txt"));
const example4 = utils.trim(@embedFile("example4.txt"));
const example_part1: ?u64 = 16;
const example2_part1: ?u64 = 11;
const example3_part1: ?u64 = 30;
const example4_part1: ?u64 = 35;
const example_part2: ?u64 = null;

test "part1 exemple" {
    const expected1 = example_part1 orelse return error.SkipZigTest;
    const expected2 = example2_part1 orelse return error.SkipZigTest;
    const expected3 = example3_part1 orelse return error.SkipZigTest;
    const expected4 = example4_part1 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected1, try part1(std.testing.allocator, example));
    try std.testing.expectEqual(expected2, try part1(std.testing.allocator, example2));
    try std.testing.expectEqual(expected3, try part1(std.testing.allocator, example3));
    try std.testing.expectEqual(expected4, try part1(std.testing.allocator, example4));
}

test "part2 exemple" {
    const expected = example_part2 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected, try part2(std.testing.allocator, example));
}
