const std = @import("std");
const utils = @import("utils");

const GridItem = enum { ground, tree };
const Grid = utils.grid.grid(GridItem, inputToGridItem);

fn inputToGridItem(c: u8) GridItem {
    if (c == '.') return .ground;
    if (c == '#') return .tree;
    @panic("invalid grid item");
}

fn hasSquare(g: *const Grid, p: utils.grid.Point, w: u64) bool {
    const topLeftIsTree = g.at(p) == .tree;
    const topRightIsTree = g.at(.{ .x = p.x, .y = p.y + w }) == .tree;
    const bottomLeftIsTree = g.at(.{ .x = p.x + w, .y = p.y }) == .tree;
    const bottomRightIsTree = g.at(.{ .x = p.x + w, .y = p.y + w }) == .tree;
    return (topLeftIsTree and bottomLeftIsTree and topRightIsTree and bottomRightIsTree);
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var g = try Grid.init(gpa, input, .ground);
    defer g.deinit();

    var sum: u64 = 0;

    var it = g.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.* == .ground) continue;

        const p = entry.key_ptr.*;
        for (p.x + 1..g.width()) |x| {
            if (g.at(.{ .x = x, .y = p.y }) != .tree) continue;
            if (hasSquare(&g, p, x - p.x)) sum += 1;
        }
    }

    return sum;
}

fn hasRotatedSquare(g: *const Grid, p: utils.grid.Point, xDelta: u64, yDelta: u64) bool {
    var currentPoint = p;
    const p1IsTree = g.at(currentPoint) == .tree;

    currentPoint.x += xDelta;
    currentPoint.y += yDelta;
    const p2IsTree = g.at(currentPoint) == .tree;

    if (yDelta > currentPoint.x) return false;

    currentPoint.x -= yDelta;
    currentPoint.y += xDelta;
    const p3IsTree = g.at(currentPoint) == .tree;

    if (xDelta > currentPoint.x) return false;
    if (yDelta > currentPoint.y) return false;
    currentPoint.x -= xDelta;
    currentPoint.y -= yDelta;
    const p4IsTree = g.at(currentPoint) == .tree;

    return (p1IsTree and p2IsTree and p3IsTree and p4IsTree);
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var g = try Grid.init(gpa, input, .ground);
    defer g.deinit();

    var sum: u64 = 0;

    var it = g.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.* == .ground) continue;

        const p = entry.key_ptr.*;

        // We have to test every tree on the right (like P1)
        for (p.x + 1..g.width()) |x| {
            if (g.at(.{ .x = x, .y = p.y }) != .tree) continue;
            if (hasSquare(&g, p, x - p.x)) sum += 1;
        }

        // And all the tree that are bottom right (no need for bottom left since a square found in bottom left will have its opposite point in bottom right)
        for (p.x + 1..g.width()) |x| {
            for (p.y + 1..g.height()) |y| {
                if (g.at(.{ .x = x, .y = y }) != .tree) continue;
                if (hasRotatedSquare(&g, p, x - p.x, y - p.y)) sum += 1;
            }
        }
    }

    return sum;
}

const example = utils.trim(@embedFile("example.txt"));
const example2 = utils.trim(@embedFile("example2.txt"));
const example3 = utils.trim(@embedFile("example3.txt"));
const example4 = utils.trim(@embedFile("example4.txt"));
const example5 = utils.trim(@embedFile("example5.txt"));
const example6 = utils.trim(@embedFile("example6.txt"));
const example7 = utils.trim(@embedFile("example7.txt"));
const example8 = utils.trim(@embedFile("example8.txt"));
const example9 = utils.trim(@embedFile("example9.txt"));
const example10 = utils.trim(@embedFile("example10.txt"));
const example11 = utils.trim(@embedFile("example11.txt"));
const example12 = utils.trim(@embedFile("example12.txt"));
const example13 = utils.trim(@embedFile("example13.txt"));
const example14 = utils.trim(@embedFile("example14.txt"));
const example15 = utils.trim(@embedFile("example15.txt"));
const example16 = utils.trim(@embedFile("example16.txt"));
const example_part1: u64 = 1;
const example2_part1: u64 = 1;
const example3_part1: u64 = 1;
const example4_part1: u64 = 1;
const example5_part1: u64 = 2;
const example6_part1: u64 = 2;
const example7_part1: u64 = 2;
const example8_part1: u64 = 2;
const example9_part1: u64 = 5;
const example10_part1: u64 = 30;
const example_part2: u64 = 1;

const example2_part2: u64 = 1;
const example3_part2: u64 = 1;
const example4_part2: u64 = 5;
const example5_part2: u64 = 2;
const example6_part2: u64 = 2;
const example7_part2: u64 = 4;
const example8_part2: u64 = 3;
const example9_part2: u64 = 6;
const example10_part2: u64 = 50;
const example11_part2: u64 = 1;
const example12_part2: u64 = 1;
const example13_part2: u64 = 1;
const example14_part2: u64 = 6;
const example15_part2: u64 = 6;
const example16_part2: u64 = 196;

test "part1 exemple" {
    try std.testing.expectEqual(example_part1, try part1(std.testing.allocator, example));
    try std.testing.expectEqual(example2_part1, try part1(std.testing.allocator, example2));
    try std.testing.expectEqual(example3_part1, try part1(std.testing.allocator, example3));
    try std.testing.expectEqual(example4_part1, try part1(std.testing.allocator, example4));
    try std.testing.expectEqual(example5_part1, try part1(std.testing.allocator, example5));
    try std.testing.expectEqual(example6_part1, try part1(std.testing.allocator, example6));
    try std.testing.expectEqual(example7_part1, try part1(std.testing.allocator, example7));
    try std.testing.expectEqual(example8_part1, try part1(std.testing.allocator, example8));
    try std.testing.expectEqual(example9_part1, try part1(std.testing.allocator, example9));
    try std.testing.expectEqual(example10_part1, try part1(std.testing.allocator, example10));
}

test "part2 exemple" {
    try std.testing.expectEqual(example_part2, try part2(std.testing.allocator, example));
    try std.testing.expectEqual(example2_part2, try part2(std.testing.allocator, example2));
    try std.testing.expectEqual(example3_part2, try part2(std.testing.allocator, example3));
    try std.testing.expectEqual(example4_part2, try part2(std.testing.allocator, example4));
    try std.testing.expectEqual(example5_part2, try part2(std.testing.allocator, example5));
    try std.testing.expectEqual(example6_part2, try part2(std.testing.allocator, example6));
    try std.testing.expectEqual(example7_part2, try part2(std.testing.allocator, example7));
    try std.testing.expectEqual(example8_part2, try part2(std.testing.allocator, example8));
    try std.testing.expectEqual(example9_part2, try part2(std.testing.allocator, example9));
    try std.testing.expectEqual(example10_part2, try part2(std.testing.allocator, example10));
    try std.testing.expectEqual(example11_part2, try part2(std.testing.allocator, example11));
    try std.testing.expectEqual(example12_part2, try part2(std.testing.allocator, example12));
    try std.testing.expectEqual(example13_part2, try part2(std.testing.allocator, example13));
    try std.testing.expectEqual(example14_part2, try part2(std.testing.allocator, example14));
    try std.testing.expectEqual(example15_part2, try part2(std.testing.allocator, example15));
    try std.testing.expectEqual(example16_part2, try part2(std.testing.allocator, example16));
}
