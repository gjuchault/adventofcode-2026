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

    var colorToIndex = std.AutoHashMap(Color, u64).init(gpa);
    defer colorToIndex.deinit();
    try colorToIndex.put(Color.Red, 1);
    try colorToIndex.put(Color.Orange, 2);
    try colorToIndex.put(Color.Yellow, 3);
    try colorToIndex.put(Color.Green, 4);
    try colorToIndex.put(Color.Blue, 5);
    try colorToIndex.put(Color.Violet, 6);

    var sum: u64 = 0;

    var currentColor = Color.Red;

    for (input) |char| {
        const targetColor = charToColor.get(char).?;

        const currentColorInt = colorToIndex.get(currentColor).?;
        const targetColorInt = colorToIndex.get(targetColor).?;

        if (targetColorInt == currentColorInt) {
            sum += 6;
        } else if (targetColorInt > currentColorInt) {
            sum += targetColorInt - currentColorInt;
        } else if (targetColorInt < currentColorInt) {
            sum += 6 - currentColorInt + targetColorInt;
        }

        currentColor = targetColor;
    }

    return sum;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var charToColor = std.AutoHashMap(u8, Color).init(gpa);
    defer charToColor.deinit();
    try charToColor.put('r', Color.Red);
    try charToColor.put('o', Color.Orange);
    try charToColor.put('y', Color.Yellow);
    try charToColor.put('g', Color.Green);
    try charToColor.put('b', Color.Blue);
    try charToColor.put('v', Color.Violet);

    var colorToIndex = std.AutoHashMap(Color, u64).init(gpa);
    defer colorToIndex.deinit();
    try colorToIndex.put(Color.Red, 1);
    try colorToIndex.put(Color.Orange, 2);
    try colorToIndex.put(Color.Yellow, 3);
    try colorToIndex.put(Color.Green, 4);
    try colorToIndex.put(Color.Blue, 5);
    try colorToIndex.put(Color.Violet, 6);

    var indexToColor = std.AutoHashMap(u64, Color).init(gpa);
    defer indexToColor.deinit();
    try indexToColor.put(1, Color.Red);
    try indexToColor.put(2, Color.Orange);
    try indexToColor.put(3, Color.Yellow);
    try indexToColor.put(4, Color.Green);
    try indexToColor.put(5, Color.Blue);
    try indexToColor.put(6, Color.Violet);

    var sum: u64 = 0;

    var availabilityByColor = std.AutoHashMap(Color, u64).init(gpa);
    defer availabilityByColor.deinit();
    try availabilityByColor.put(Color.Red, 0);
    try availabilityByColor.put(Color.Orange, 0);
    try availabilityByColor.put(Color.Yellow, 0);
    try availabilityByColor.put(Color.Green, 0);
    try availabilityByColor.put(Color.Blue, 0);
    try availabilityByColor.put(Color.Violet, 0);
    for (input) |char| {
        const color = charToColor.get(char).?;
        try availabilityByColor.put(color, availabilityByColor.get(color).? + 1);
    }

    var currentColor = Color.Red;
    var currentColorIndex = colorToIndex.get(currentColor).?;
    while (true) {
        // 1. get farthest color from firstColor, with >= 1 available
        var exhaustedSelf = false;
        var farthestColor: ?Color = null;
        var farthestColorDistance: u64 = 0;
        var farthestColorAvailability: u64 = 0;
        for (1..7) |colorIndexToTest| {
            const colorToTest = indexToColor.get(colorIndexToTest).?;
            const colorToTestAvailability = availabilityByColor.get(colorToTest).?;

            if (colorToTestAvailability == 0) continue;
            if (colorIndexToTest == currentColorIndex and colorToTestAvailability > 0) {
                sum += 6 * colorToTestAvailability;
                try availabilityByColor.put(currentColor, 0);
                exhaustedSelf = true;
                break;
            }

            var distance: u64 = 0;
            if (colorIndexToTest > currentColorIndex) {
                distance = colorIndexToTest - currentColorIndex;
            } else if (colorIndexToTest < currentColorIndex) {
                distance = 6 - currentColorIndex + colorIndexToTest;
            }

            if (distance > farthestColorDistance) {
                farthestColor = colorToTest;
                farthestColorDistance = distance;
                farthestColorAvailability = colorToTestAvailability;
            }
        }

        if (exhaustedSelf) continue;

        // 1b. if none, break (aka. we've exhausted)
        if (farthestColor == null) {
            break;
        }

        // 2. add distance to color, then 6 * available - 1 (since we've used one to reach)
        sum += farthestColorDistance + 6 * (farthestColorAvailability - 1);

        // 3. exhaust availability
        try availabilityByColor.put(farthestColor.?, 0);

        // 4. set new color
        currentColor = farthestColor.?;
        currentColorIndex = colorToIndex.get(farthestColor.?).?;
    }

    return sum;
}

const example = utils.trim(@embedFile("example.txt"));
const example2 = utils.trim(@embedFile("example2.txt"));
const example3 = utils.trim(@embedFile("example3.txt"));
const example4 = utils.trim(@embedFile("example4.txt"));
const example_part1: ?u64 = 16;
const example2_part1: ?u64 = 11;
const example3_part1: ?u64 = 30;
const example4_part1: ?u64 = 35;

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

const example5 = utils.trim(@embedFile("example5.txt"));
const example6 = utils.trim(@embedFile("example6.txt"));
const example7 = utils.trim(@embedFile("example7.txt"));
const example8 = utils.trim(@embedFile("example8.txt"));
const example5_part2: ?u64 = 32;
const example6_part2: ?u64 = 33;
const example7_part2: ?u64 = 55;
const example8_part2: ?u64 = 103;
test "part2 exemple" {
    const expected5 = example5_part2 orelse return error.SkipZigTest;
    const expected6 = example6_part2 orelse return error.SkipZigTest;
    const expected7 = example7_part2 orelse return error.SkipZigTest;
    const expected8 = example8_part2 orelse return error.SkipZigTest;
    try std.testing.expectEqual(expected5, try part2(std.testing.allocator, example5));
    try std.testing.expectEqual(expected6, try part2(std.testing.allocator, example6));
    try std.testing.expectEqual(expected7, try part2(std.testing.allocator, example7));
    try std.testing.expectEqual(expected8, try part2(std.testing.allocator, example8));
}
