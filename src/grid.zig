const std = @import("std");

pub const Point = struct {
    x: usize,
    y: usize,

    pub fn lessThan(_: void, a: Point, b: Point) bool {
        return if (a.y == b.y) a.x < b.x else a.y < b.y;
    }

    pub fn eql(self: Point, other: Point) bool {
        return self.x == other.x and self.y == other.y;
    }

    pub fn lineTo(self: Point, other: Point) error{NotAligned}!RectIterator {
        if (other.x != self.x and other.y != self.y) return error.NotAligned;
        return self.rectangleTo(other, false);
    }

    pub fn rectangleTo(self: Point, other: Point, only_edges: bool) RectIterator {
        const min_x = @min(self.x, other.x);
        const min_y = @min(self.y, other.y);
        return .{
            .min_x = min_x,
            .max_x = @max(self.x, other.x),
            .min_y = min_y,
            .max_y = @max(self.y, other.y),
            .x = min_x,
            .y = min_y,
            .only_edges = only_edges,
        };
    }
};

pub const RectIterator = struct {
    min_x: usize,
    max_x: usize,
    min_y: usize,
    max_y: usize,
    x: usize,
    y: usize,
    only_edges: bool,

    pub fn next(it: *RectIterator) ?Point {
        if (it.y > it.max_y) return null;
        const p: Point = .{ .x = it.x, .y = it.y };
        if (it.x == it.max_x) {
            it.x = it.min_x;
            it.y += 1;
        } else if (it.only_edges and it.x == it.min_x and it.y != it.min_y and it.y != it.max_y) {
            // Ligne intérieure : on saute directement au bord droit.
            it.x = it.max_x;
        } else {
            it.x += 1;
        }
        return p;
    }
};

pub fn noop(comptime Out: type, value: Out) fn (u8) Out {
    return struct {
        pub fn f(_: u8) Out {
            return value;
        }
    }.f;
}

pub fn identity(c: u8) u8 {
    return c;
}

pub const CharGrid = grid(u8, identity);

pub fn grid(
    comptime GridItem: type,
    inputToGridItem: fn (u8) GridItem,
) type {
    return struct {
        const Grid = @This();
        const Map = std.AutoHashMap(Point, GridItem);
        pub const Entry = struct { key: Point, value: GridItem };

        map: Map,
        empty_item: GridItem,
        max_y: usize,
        max_x: usize,

        pub fn init(allocator: std.mem.Allocator, input: []const u8, empty_item: GridItem) !Grid {
            var g = Grid.initEmpty(allocator, empty_item);
            errdefer g.deinit();

            var lines = std.mem.splitScalar(u8, input, '\n');
            var y: usize = 0;
            while (lines.next()) |raw_line| {
                const line = std.mem.trimEnd(u8, raw_line, "\r");
                for (line, 0..) |char, x| {
                    try g.set(.{ .x = x, .y = y }, inputToGridItem(char));
                }

                y += 1;
            }

            return g;
        }

        pub fn initEmpty(allocator: std.mem.Allocator, empty_item: GridItem) Grid {
            return Grid{ .max_y = 0, .max_x = 0, .empty_item = empty_item, .map = .init(allocator) };
        }

        pub fn deinit(self: *Grid) void {
            self.map.deinit();
        }

        pub fn at(self: *const Grid, p: Point) GridItem {
            return self.map.get(p) orelse self.empty_item;
        }

        pub fn get(self: *const Grid, x: isize, y: isize) ?GridItem {
            return self.at(self.toPoint(x, y) orelse return null);
        }

        pub fn set(self: *Grid, p: Point, item: GridItem) !void {
            if (p.x > self.max_x) self.max_x = p.x;
            if (p.y > self.max_y) self.max_y = p.y;

            try self.map.put(p, item);
        }

        pub fn iterator(self: *const Grid) Map.Iterator {
            return self.map.iterator();
        }

        pub fn height(self: *const Grid) usize {
            return self.max_y + 1;
        }

        pub fn width(self: *const Grid) usize {
            return self.max_x + 1;
        }

        pub fn inBounds(self: *const Grid, x: isize, y: isize) bool {
            return x >= 0 and y >= 0 and x < self.width() and y < self.height();
        }

        fn toPoint(self: *const Grid, x: isize, y: isize) ?Point {
            if (!self.inBounds(x, y)) return null;
            return .{ .x = @intCast(x), .y = @intCast(y) };
        }

        pub fn offset(self: *const Grid, p: Point, dx: isize, dy: isize) ?Point {
            const x = std.math.cast(isize, p.x) orelse return null;
            const y = std.math.cast(isize, p.y) orelse return null;
            return self.toPoint(x + dx, y + dy);
        }

        pub fn pointTop(self: *const Grid, p: Point) ?Point {
            return self.offset(p, 0, -1);
        }
        pub fn pointDown(self: *const Grid, p: Point) ?Point {
            return self.offset(p, 0, 1);
        }
        pub fn pointLeft(self: *const Grid, p: Point) ?Point {
            return self.offset(p, -1, 0);
        }
        pub fn pointRight(self: *const Grid, p: Point) ?Point {
            return self.offset(p, 1, 0);
        }
        pub fn pointTopLeft(self: *const Grid, p: Point) ?Point {
            return self.offset(p, -1, -1);
        }
        pub fn pointTopRight(self: *const Grid, p: Point) ?Point {
            return self.offset(p, 1, -1);
        }
        pub fn pointBottomLeft(self: *const Grid, p: Point) ?Point {
            return self.offset(p, -1, 1);
        }
        pub fn pointBottomRight(self: *const Grid, p: Point) ?Point {
            return self.offset(p, 1, 1);
        }

        pub const Neighbors = struct {
            buf: [8]Point = undefined,
            len: usize = 0,

            pub fn slice(n: *Neighbors) []Point {
                return n.buf[0..n.len];
            }
        };

        pub fn adjacents(self: *const Grid, p: Point, diagonals: bool) Neighbors {
            const dirs = [8][2]isize{
                .{ 0, -1 },  .{ 0, 1 },  .{ -1, 0 }, .{ 1, 0 },
                .{ -1, -1 }, .{ 1, -1 }, .{ -1, 1 }, .{ 1, 1 },
            };
            var n: Neighbors = .{};
            for (dirs[0..if (diagonals) 8 else 4]) |d| {
                if (self.offset(p, d[0], d[1])) |q| {
                    n.buf[n.len] = q;
                    n.len += 1;
                }
            }
            return n;
        }

        pub const CrossIterator = struct {
            grid: *const Grid,
            center: Point,
            i: usize = 0,

            pub fn next(it: *CrossIterator) ?Entry {
                const h = it.grid.height();
                while (it.i < h + it.grid.width()) {
                    const i = it.i;
                    it.i += 1;
                    const p: Point = if (i < h)
                        .{ .x = it.center.x, .y = i }
                    else
                        .{ .x = i - h, .y = it.center.y };
                    if (p.eql(it.center)) continue;
                    return .{ .key = p, .value = it.grid.at(p) };
                }
                return null;
            }
        };

        pub fn cross(self: *const Grid, p: Point) CrossIterator {
            return .{ .grid = self, .center = p };
        }

        const BorderSet = struct {
            items: []const GridItem,
            fn contains(b: BorderSet, item: GridItem) bool {
                for (b.items) |i| if (i == item) return true;
                return false;
            }
        };

        pub fn isPointInArea(self: *const Grid, p: Point, borders: []const GridItem) !bool {
            const border_type: BorderSet = .{ .items = borders };
            if (border_type.contains(self.at(p))) return true;

            const horizontal_origin = Point{ .x = 0, .y = p.y };
            const horizontal_target = Point{ .x = self.width() - 1, .y = p.y };
            const vertical_origin = Point{ .x = p.x, .y = 0 };
            const vertical_target = Point{ .x = p.x, .y = self.height() - 1 };

            var horizontal_intersection_count: usize = 0;
            var last_point_type: GridItem = self.empty_item;
            for (horizontal_origin.x..horizontal_target.x) |x| {
                const horizontal_line_point = Point{ .x = x, .y = p.y };
                const horizontal_line_point_value = self.at(horizontal_line_point);
                if (horizontal_line_point.eql(p)) break;
                // if we're looping on the border, it doesn't count as multiple intersection
                if (border_type.contains(last_point_type) and border_type.contains(horizontal_line_point_value)) continue;

                last_point_type = horizontal_line_point_value;
                if (border_type.contains(last_point_type)) {
                    horizontal_intersection_count += 1;
                }
            }
            if (try std.math.mod(usize, horizontal_intersection_count, 2) == 0) return false;

            var vertical_intersection_count: usize = 0;
            last_point_type = self.empty_item;
            for (vertical_origin.y..vertical_target.y) |y| {
                const vertical_line_point = Point{ .x = p.x, .y = y };
                const vertical_line_point_value = self.at(vertical_line_point);
                if (vertical_line_point.eql(p)) break;
                // if we're looping on the border, it doesn't count as multiple intersection
                if (border_type.contains(last_point_type) and border_type.contains(vertical_line_point_value)) continue;

                last_point_type = vertical_line_point_value;
                if (border_type.contains(last_point_type)) {
                    vertical_intersection_count += 1;
                }
            }
            if (try std.math.mod(usize, vertical_intersection_count, 2) == 0) return false;

            return true;
        }

        pub fn toStr(self: *const Grid, allocator: std.mem.Allocator, gridItemToChar: fn (GridItem) u8) ![]const u8 {
            var str = try std.ArrayList(u8).initCapacity(allocator, self.width() * self.height() + self.height());
            errdefer str.deinit(allocator);

            for (0..self.height()) |y| {
                for (0..self.width()) |x| {
                    str.appendAssumeCapacity(gridItemToChar(self.at(.{ .x = x, .y = y })));
                }
                if (y < self.height() - 1) {
                    str.appendAssumeCapacity('\n');
                }
            }

            return str.toOwnedSlice(allocator);
        }
    };
}

// ── Tests ──────────────────────────────────────────────────────────────

const testing = std.testing;

const _GridItem = enum { dot, star };
fn _inputToGridItem(c: u8) _GridItem {
    return if (c == '.') _GridItem.dot else _GridItem.star;
}
const _Grid = grid(_GridItem, _inputToGridItem);
fn _testGrid() !_Grid {
    return try _Grid.init(testing.allocator, ".....\n..*..\n.....", .dot);
}

fn collect(it: anytype, buf: []Point) []Point {
    var n: usize = 0;
    while (it.next()) |p| : (n += 1) buf[n] = p;
    return buf[0..n];
}

fn expectSortedPoints(expected: []const Point, actual: []Point) !void {
    std.mem.sort(Point, actual, {}, Point.lessThan);
    try testing.expectEqualSlices(Point, expected, actual);
}

test "height, width" {
    var g = try _testGrid();
    defer g.deinit();

    try testing.expectEqual(3, g.height());
    try testing.expectEqual(5, g.width());
}

test "adjacents" {
    var g = try _testGrid();
    defer g.deinit();

    var n = g.adjacents(.{ .x = 0, .y = 0 }, true);
    try expectSortedPoints(&.{ .{ .x = 1, .y = 0 }, .{ .x = 0, .y = 1 }, .{ .x = 1, .y = 1 } }, n.slice());
    n = g.adjacents(.{ .x = 0, .y = 0 }, false);
    try expectSortedPoints(&.{ .{ .x = 1, .y = 0 }, .{ .x = 0, .y = 1 } }, n.slice());

    n = g.adjacents(.{ .x = 0, .y = 1 }, true);
    try expectSortedPoints(&.{ .{ .x = 0, .y = 0 }, .{ .x = 1, .y = 0 }, .{ .x = 1, .y = 1 }, .{ .x = 0, .y = 2 }, .{ .x = 1, .y = 2 } }, n.slice());
    n = g.adjacents(.{ .x = 0, .y = 1 }, false);
    try expectSortedPoints(&.{ .{ .x = 0, .y = 0 }, .{ .x = 1, .y = 1 }, .{ .x = 0, .y = 2 } }, n.slice());

    n = g.adjacents(.{ .x = 1, .y = 1 }, true);
    try expectSortedPoints(&.{ .{ .x = 0, .y = 0 }, .{ .x = 1, .y = 0 }, .{ .x = 2, .y = 0 }, .{ .x = 0, .y = 1 }, .{ .x = 2, .y = 1 }, .{ .x = 0, .y = 2 }, .{ .x = 1, .y = 2 }, .{ .x = 2, .y = 2 } }, n.slice());
    n = g.adjacents(.{ .x = 1, .y = 1 }, false);
    try expectSortedPoints(&.{ .{ .x = 1, .y = 0 }, .{ .x = 0, .y = 1 }, .{ .x = 2, .y = 1 }, .{ .x = 1, .y = 2 } }, n.slice());

    n = g.adjacents(.{ .x = 4, .y = 2 }, true);
    try expectSortedPoints(&.{ .{ .x = 3, .y = 1 }, .{ .x = 4, .y = 1 }, .{ .x = 3, .y = 2 } }, n.slice());
    n = g.adjacents(.{ .x = 4, .y = 2 }, false);
    try expectSortedPoints(&.{ .{ .x = 4, .y = 1 }, .{ .x = 3, .y = 2 } }, n.slice());

    // Point hors grille (y = 3 sur une grille de hauteur 3) : seuls les voisins dans la grille.
    n = g.adjacents(.{ .x = 4, .y = 3 }, true);
    try expectSortedPoints(&.{ .{ .x = 3, .y = 2 }, .{ .x = 4, .y = 2 } }, n.slice());
    n = g.adjacents(.{ .x = 4, .y = 3 }, false);
    try expectSortedPoints(&.{.{ .x = 4, .y = 2 }}, n.slice());
}

test "Point.eql" {
    const p1 = Point{ .x = 1, .y = 2 };
    try testing.expect(p1.eql(.{ .x = 1, .y = 2 }));
    try testing.expect(!p1.eql(.{ .x = 1, .y = 3 }));
    try testing.expect(!p1.eql(.{ .x = 2, .y = 2 }));
}

test "Point.lessThan" {
    const p1 = Point{ .x = 1, .y = 0 };
    const p2 = Point{ .x = 2, .y = 0 };
    const p3 = Point{ .x = 1, .y = 1 };
    const p4 = Point{ .x = 0, .y = 1 };

    try testing.expect(Point.lessThan({}, p1, p2));
    try testing.expect(Point.lessThan({}, p1, p3));
    try testing.expect(Point.lessThan({}, p4, p3));
    try testing.expect(!Point.lessThan({}, p2, p1));
    try testing.expect(!Point.lessThan({}, p3, p1));
}

test "Point.lineTo" {
    var buf: [8]Point = undefined;
    const vertical: []const Point = &.{ .{ .x = 2, .y = 1 }, .{ .x = 2, .y = 2 }, .{ .x = 2, .y = 3 }, .{ .x = 2, .y = 4 } };
    const horizontal: []const Point = &.{ .{ .x = 1, .y = 3 }, .{ .x = 2, .y = 3 }, .{ .x = 3, .y = 3 }, .{ .x = 4, .y = 3 } };

    var it = try (Point{ .x = 2, .y = 1 }).lineTo(.{ .x = 2, .y = 4 });
    try testing.expectEqualSlices(Point, vertical, collect(&it, &buf));
    it = try (Point{ .x = 2, .y = 4 }).lineTo(.{ .x = 2, .y = 1 });
    try testing.expectEqualSlices(Point, vertical, collect(&it, &buf));
    it = try (Point{ .x = 1, .y = 3 }).lineTo(.{ .x = 4, .y = 3 });
    try testing.expectEqualSlices(Point, horizontal, collect(&it, &buf));
    it = try (Point{ .x = 4, .y = 3 }).lineTo(.{ .x = 1, .y = 3 });
    try testing.expectEqualSlices(Point, horizontal, collect(&it, &buf));

    it = try (Point{ .x = 2, .y = 3 }).lineTo(.{ .x = 2, .y = 3 });
    try testing.expectEqualSlices(Point, &.{.{ .x = 2, .y = 3 }}, collect(&it, &buf));
    it = try (Point{ .x = 5, .y = 2 }).lineTo(.{ .x = 5, .y = 3 });
    try testing.expectEqualSlices(Point, &.{ .{ .x = 5, .y = 2 }, .{ .x = 5, .y = 3 } }, collect(&it, &buf));

    try testing.expectError(error.NotAligned, (Point{ .x = 1, .y = 2 }).lineTo(.{ .x = 3, .y = 4 }));
}

test "Point.rectangleTo" {
    var buf: [16]Point = undefined;
    var it = (Point{ .x = 3, .y = 4 }).rectangleTo(.{ .x = 1, .y = 2 }, false);
    try testing.expectEqualSlices(Point, &.{
        .{ .x = 1, .y = 2 }, .{ .x = 2, .y = 2 }, .{ .x = 3, .y = 2 },
        .{ .x = 1, .y = 3 }, .{ .x = 2, .y = 3 }, .{ .x = 3, .y = 3 },
        .{ .x = 1, .y = 4 }, .{ .x = 2, .y = 4 }, .{ .x = 3, .y = 4 },
    }, collect(&it, &buf));

    it = (Point{ .x = 1, .y = 2 }).rectangleTo(.{ .x = 3, .y = 4 }, true);
    try testing.expectEqualSlices(Point, &.{
        .{ .x = 1, .y = 2 }, .{ .x = 2, .y = 2 }, .{ .x = 3, .y = 2 },
        .{ .x = 1, .y = 3 }, .{ .x = 3, .y = 3 }, .{ .x = 1, .y = 4 },
        .{ .x = 2, .y = 4 }, .{ .x = 3, .y = 4 },
    }, collect(&it, &buf));

    // Contour d'un rectangle d'une seule colonne : pas de doublon.
    it = (Point{ .x = 1, .y = 0 }).rectangleTo(.{ .x = 1, .y = 2 }, true);
    try testing.expectEqual(3, collect(&it, &buf).len);
}

test "Grid.init" {
    var g = try _Grid.init(testing.allocator, ".*\n*.", .dot);
    defer g.deinit();

    try testing.expectEqual(2, g.height());
    try testing.expectEqual(2, g.width());
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 0, .y = 0 }));
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 1, .y = 0 }));
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 0, .y = 1 }));
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 1, .y = 1 }));
}

test "Grid.init CRLF" {
    var g = try _Grid.init(testing.allocator, ".*\r\n*.", .dot);
    defer g.deinit();

    try testing.expectEqual(2, g.width());
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 0, .y = 1 }));
}

test "Grid.initEmpty" {
    var g = _Grid.initEmpty(testing.allocator, .dot);
    defer g.deinit();

    // initEmpty part de max_x = max_y = 0 : height/width valent 1.
    try testing.expectEqual(1, g.height());
    try testing.expectEqual(1, g.width());
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 0, .y = 0 }));
}

test "Grid.at" {
    var g = try _testGrid();
    defer g.deinit();

    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 0, .y = 0 }));
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 1, .y = 0 }));
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 2, .y = 1 }));
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 0, .y = 2 }));
    // Hors grille : empty_item
    try testing.expectEqual(_GridItem.dot, g.at(.{ .x = 10, .y = 10 }));
}

test "Grid.get / inBounds (CharGrid)" {
    var g = try CharGrid.init(testing.allocator, "ab\r\ncd", '.');
    defer g.deinit();

    try testing.expectEqual(2, g.width());
    try testing.expectEqual(2, g.height());
    try testing.expectEqual('d', g.at(.{ .x = 1, .y = 1 }));
    try testing.expectEqual('d', g.get(1, 1).?);
    try testing.expect(g.get(-1, 0) == null);
    try testing.expect(g.get(2, 0) == null);
    try testing.expect(g.inBounds(0, 1));
    try testing.expect(!g.inBounds(0, 2));
}

test "Grid.set" {
    var g = _Grid.initEmpty(testing.allocator, .dot);
    defer g.deinit();

    try g.set(.{ .x = 5, .y = 3 }, .star);
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 5, .y = 3 }));
    try testing.expectEqual(6, g.width());
    try testing.expectEqual(4, g.height());

    try g.set(.{ .x = 0, .y = 0 }, .star);
    try testing.expectEqual(_GridItem.star, g.at(.{ .x = 0, .y = 0 }));
}

test "Grid.point* directions" {
    var g = try _testGrid();
    defer g.deinit();
    const P = ?Point;

    try testing.expectEqual(@as(P, null), g.pointTop(.{ .x = 0, .y = 0 }));
    try testing.expectEqual(@as(P, .{ .x = 1, .y = 0 }), g.pointTop(.{ .x = 1, .y = 1 }));

    try testing.expectEqual(@as(P, null), g.pointDown(.{ .x = 0, .y = 2 }));
    try testing.expectEqual(@as(P, .{ .x = 2, .y = 1 }), g.pointDown(.{ .x = 2, .y = 0 }));

    try testing.expectEqual(@as(P, null), g.pointLeft(.{ .x = 0, .y = 0 }));
    try testing.expectEqual(@as(P, .{ .x = 3, .y = 2 }), g.pointLeft(.{ .x = 4, .y = 2 }));

    try testing.expectEqual(@as(P, null), g.pointRight(.{ .x = 4, .y = 0 }));
    try testing.expectEqual(@as(P, .{ .x = 1, .y = 2 }), g.pointRight(.{ .x = 0, .y = 2 }));

    try testing.expectEqual(@as(P, null), g.pointTopLeft(.{ .x = 0, .y = 1 }));
    try testing.expectEqual(@as(P, null), g.pointTopLeft(.{ .x = 1, .y = 0 }));
    try testing.expectEqual(@as(P, .{ .x = 3, .y = 1 }), g.pointTopLeft(.{ .x = 4, .y = 2 }));

    try testing.expectEqual(@as(P, null), g.pointTopRight(.{ .x = 4, .y = 1 }));
    try testing.expectEqual(@as(P, null), g.pointTopRight(.{ .x = 1, .y = 0 }));
    try testing.expectEqual(@as(P, .{ .x = 1, .y = 1 }), g.pointTopRight(.{ .x = 0, .y = 2 }));

    try testing.expectEqual(@as(P, null), g.pointBottomLeft(.{ .x = 0, .y = 1 }));
    try testing.expectEqual(@as(P, null), g.pointBottomLeft(.{ .x = 1, .y = 2 }));
    try testing.expectEqual(@as(P, .{ .x = 3, .y = 2 }), g.pointBottomLeft(.{ .x = 4, .y = 1 }));

    try testing.expectEqual(@as(P, null), g.pointBottomRight(.{ .x = 4, .y = 1 }));
    try testing.expectEqual(@as(P, null), g.pointBottomRight(.{ .x = 1, .y = 2 }));
    try testing.expectEqual(@as(P, .{ .x = 1, .y = 2 }), g.pointBottomRight(.{ .x = 0, .y = 1 }));

    // Point déjà hors grille : plus de voisin fantôme vers l'extérieur.
    try testing.expectEqual(@as(P, null), g.pointDown(.{ .x = 0, .y = 5 }));
    try testing.expectEqual(@as(P, null), g.pointRight(.{ .x = 7, .y = 0 }));
}

test "Grid.cross" {
    var g = try _testGrid();
    defer g.deinit();

    var buf: [8]Point = undefined;
    var n: usize = 0;
    var it = g.cross(.{ .x = 2, .y = 1 });
    while (it.next()) |e| : (n += 1) {
        try testing.expectEqual(g.at(e.key), e.value);
        buf[n] = e.key;
    }
    // Colonne 2 : (2,0), (2,2) ; ligne 1 : (0,1), (1,1), (3,1), (4,1)
    try expectSortedPoints(&.{
        .{ .x = 2, .y = 0 }, .{ .x = 0, .y = 1 }, .{ .x = 1, .y = 1 },
        .{ .x = 3, .y = 1 }, .{ .x = 4, .y = 1 }, .{ .x = 2, .y = 2 },
    }, buf[0..n]);
}

test "Grid.toStr" {
    var g = try _testGrid();
    defer g.deinit();

    const str = try g.toStr(testing.allocator, struct {
        fn toChar(item: _GridItem) u8 {
            return if (item == .dot) '.' else '*';
        }
    }.toChar);
    defer testing.allocator.free(str);
    try testing.expectEqualStrings(".....\n..*..\n.....", str);

    var cg = try CharGrid.init(testing.allocator, "ABC\nDEF", ' ');
    defer cg.deinit();
    const cstr = try cg.toStr(testing.allocator, identity);
    defer testing.allocator.free(cstr);
    try testing.expectEqualStrings("ABC\nDEF", cstr);
}

test "Grid.iterator" {
    var g = try _testGrid();
    defer g.deinit();

    var count: usize = 0;
    var it = g.iterator();
    while (it.next()) |entry| : (count += 1) {
        try testing.expectEqual(entry.value_ptr.*, g.at(entry.key_ptr.*));
    }
    try testing.expectEqual(15, count);
}

test "Grid.isPointInArea" {
    const input =
        \\............
        \\.......#####
        \\.......#...#
        \\..######...#
        \\..#........#
        \\..########.#
        \\.........#.#
        \\.........###
    ;
    var g = try CharGrid.init(testing.allocator, input, '.');
    defer g.deinit();
    const borders: []const u8 = &.{'#'};

    const cases = [_]struct { x: usize, y: usize, inside: bool }{
        .{ .x = 0, .y = 0, .inside = false },
        .{ .x = 1, .y = 0, .inside = false },
        .{ .x = 7, .y = 1, .inside = true },
        .{ .x = 7, .y = 2, .inside = true },
        .{ .x = 8, .y = 2, .inside = true },
        .{ .x = 9, .y = 2, .inside = true },
        .{ .x = 10, .y = 2, .inside = true },
        .{ .x = 3, .y = 4, .inside = true },
        .{ .x = 4, .y = 4, .inside = true },
        .{ .x = 5, .y = 4, .inside = true },
        .{ .x = 2, .y = 4, .inside = true },
        .{ .x = 0, .y = 4, .inside = false },
        .{ .x = 1, .y = 4, .inside = false },
        .{ .x = 8, .y = 6, .inside = false },
        .{ .x = 9, .y = 6, .inside = true },
        .{ .x = 9, .y = 1, .inside = true },
        .{ .x = 5, .y = 3, .inside = true },
    };
    for (cases) |c| {
        try testing.expectEqual(c.inside, try g.isPointInArea(.{ .x = c.x, .y = c.y }, borders));
    }
}
