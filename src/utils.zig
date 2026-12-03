//! Helpers partagés : lecture de fichiers et parsing courant pour l'AoC.
const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

/// Grilles 2D : `utils.grid.CharGrid` (caractères bruts) ou `utils.grid.grid(Item, charToItem)`.
pub const grid = @import("grid.zig");

pub const InputKind = enum { input, example };

/// Lit un fichier entier. Le résultat appartient à l'appelant.
pub fn readFile(io: Io, gpa: Allocator, path: []const u8) ![]u8 {
    return Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited) catch |err| {
        std.log.err("impossible de lire '{s}': {t}", .{ path, err });
        return err;
    };
}

/// Chemin de l'input d'un jour : `src/dayXX/input.txt` ou `src/dayXX/example.txt`.
pub fn inputPath(gpa: Allocator, day: u8, kind: InputKind) ![]u8 {
    return std.fmt.allocPrint(gpa, "src/day{d:0>2}/{t}.txt", .{ day, kind });
}

/// Lit l'input d'un jour et retire les espaces/retours à la ligne finaux.
pub fn readInput(io: Io, gpa: Allocator, day: u8, kind: InputKind) ![]const u8 {
    const path = try inputPath(gpa, day, kind);
    defer gpa.free(path);
    return trim(try readFile(io, gpa, path));
}

/// Retire espaces, tabulations et `\r\n` en début/fin.
pub fn trim(s: []const u8) []const u8 {
    return std.mem.trim(u8, s, " \t\r\n");
}

/// Itère sur les lignes (gère les fins de ligne Windows `\r\n`).
pub fn lines(input: []const u8) LineIterator {
    return .{ .inner = std.mem.splitScalar(u8, input, '\n') };
}

pub const LineIterator = struct {
    inner: std.mem.SplitIterator(u8, .scalar),

    pub fn next(self: *LineIterator) ?[]const u8 {
        const line = self.inner.next() orelse return null;
        return std.mem.trimEnd(u8, line, "\r");
    }
};

/// Découpe en blocs séparés par une ligne vide.
pub fn blocks(input: []const u8) std.mem.SplitIterator(u8, .sequence) {
    const sep = if (std.mem.indexOf(u8, input, "\r\n") != null) "\r\n\r\n" else "\n\n";
    return std.mem.splitSequence(u8, input, sep);
}

/// Itère sur les tokens séparés par espaces/virgules.
pub fn tokens(input: []const u8) std.mem.TokenIterator(u8, .any) {
    return std.mem.tokenizeAny(u8, input, " ,\t\r\n");
}

/// Extrait tous les entiers (signés si T est signé) d'un texte quelconque.
pub fn parseInts(comptime T: type, gpa: Allocator, input: []const u8) ![]T {
    var list: std.ArrayList(T) = .empty;
    errdefer list.deinit(gpa);
    const signed = @typeInfo(T).int.signedness == .signed;

    var i: usize = 0;
    while (i < input.len) {
        const neg = signed and input[i] == '-' and i + 1 < input.len and std.ascii.isDigit(input[i + 1]);
        if (!neg and !std.ascii.isDigit(input[i])) {
            i += 1;
            continue;
        }
        const start = i;
        i += 1;
        while (i < input.len and std.ascii.isDigit(input[i])) i += 1;
        try list.append(gpa, try std.fmt.parseInt(T, input[start..i], 10));
    }
    return list.toOwnedSlice(gpa);
}

test lines {
    var it = lines("a\r\nb\nc");
    try std.testing.expectEqualStrings("a", it.next().?);
    try std.testing.expectEqualStrings("b", it.next().?);
    try std.testing.expectEqualStrings("c", it.next().?);
    try std.testing.expect(it.next() == null);
}

test parseInts {
    const gpa = std.testing.allocator;
    const nums = try parseInts(i32, gpa, "x=12, y=-3 -> 7");
    defer gpa.free(nums);
    try std.testing.expectEqualSlices(i32, &.{ 12, -3, 7 }, nums);
}

test {
    _ = grid;
}
