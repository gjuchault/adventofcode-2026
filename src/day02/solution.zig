const std = @import("std");
const utils = @import("utils");

const Color = enum {
    red,
    orange,
    yellow,
    green,
    blue,
    violet,

    fn fromChar(char: u8) Color {
        return switch (char) {
            'r' => .red,
            'o' => .orange,
            'y' => .yellow,
            'g' => .green,
            'b' => .blue,
            'v' => .violet,
            else => unreachable,
        };
    }

    /// From 1 to 6: reaching the same color takes a full turn.
    fn distanceTo(current: Color, target: Color) u64 {
        const currentIndex: u64 = @backingInt(current);
        const targetIndex: u64 = @backingInt(target);

        if (targetIndex > currentIndex) return targetIndex - currentIndex;
        return 6 - currentIndex + targetIndex;
    }
};

pub fn part1(_: std.mem.Allocator, input: []const u8) !u64 {
    var sum: u64 = 0;
    var currentColor: Color = .red;

    for (input) |char| {
        const targetColor: Color = .fromChar(char);
        sum += currentColor.distanceTo(targetColor);
        currentColor = targetColor;
    }

    return sum;
}

pub fn part2(_: std.mem.Allocator, input: []const u8) !u64 {
    var availabilityByColor: std.EnumArray(Color, u64) = .initFill(0);
    for (input) |char| availabilityByColor.getPtr(.fromChar(char)).* += 1;

    var sum: u64 = 0;
    var currentColor: Color = .red;

    while (true) {
        // 1. get farthest color from currentColor, with >= 1 available
        var farthestColor: ?Color = null;
        var farthestDistance: u64 = 0;
        for (std.enums.values(Color)) |colorToTest| {
            if (availabilityByColor.get(colorToTest) == 0) continue;

            const distance = currentColor.distanceTo(colorToTest);
            if (distance > farthestDistance) {
                farthestColor = colorToTest;
                farthestDistance = distance;
            }
        }

        // 1b. if none, break (aka. we've exhausted)
        const targetColor = farthestColor orelse break;

        // 2. add distance to color, then 6 * (available - 1) (since we've used one to reach)
        sum += farthestDistance + 6 * (availabilityByColor.get(targetColor) - 1);

        // 3. exhaust availability
        availabilityByColor.set(targetColor, 0);

        // 4. set new color
        currentColor = targetColor;
    }

    return sum;
}

test "part1 exemple" {
    inline for (.{
        .{ "example.txt", 16 },
        .{ "example2.txt", 11 },
        .{ "example3.txt", 30 },
        .{ "example4.txt", 35 },
    }) |case| {
        const input = utils.trim(@embedFile(case[0]));
        try std.testing.expectEqual(case[1], try part1(std.testing.allocator, input));
    }
}

test "part2 exemple" {
    inline for (.{
        .{ "example5.txt", 32 },
        .{ "example6.txt", 33 },
        .{ "example7.txt", 55 },
        .{ "example8.txt", 103 },
    }) |case| {
        const input = utils.trim(@embedFile(case[0]));
        try std.testing.expectEqual(case[1], try part2(std.testing.allocator, input));
    }
}
