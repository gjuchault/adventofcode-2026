//! CLI Advent of Code.
//!
//!   aoc <jour> [partie] [-e|--example] [-i|--input <fichier>]
//!   aoc all [-e]
//!   aoc new <jour>
const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const utils = @import("utils");
const days = @import("days");

const max_day = 25;

const usage =
    \\Usage :
    \\  aoc <jour> [partie] [-e|--example] [-i|--input <fichier>]
    \\      Lance un jour (les deux parties par défaut).
    \\      Input par défaut : src/dayXX/input.txt (ou example.txt avec -e).
    \\  aoc all [-e]        Lance tous les jours disponibles.
    \\  aoc new <jour>      Crée src/dayXX/ à partir du template.
    \\  aoc help            Affiche cette aide.
    \\
    \\Via zig : zig build run -- <args>   |   tests : zig build test [-Dday=N]
    \\
;

const Options = struct {
    day: u8 = 0,
    part: ?u2 = null,
    kind: utils.InputKind = .input,
    input_path: ?[]const u8 = null,
};

/// La console Windows utilise par défaut la page de code OEM (850/437) :
/// on la passe en UTF-8 pour que les accents s'affichent correctement.
extern "kernel32" fn SetConsoleOutputCP(code_page: c_uint) callconv(.winapi) c_int;

pub fn main(init: std.process.Init) !void {
    if (@import("builtin").os.tag == .windows) _ = SetConsoleOutputCP(65001);
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    var stdout_buf: [4096]u8 = undefined;
    // Streaming : évite les écritures positionnelles quand stdout est redirigé vers un fichier.
    var stdout_fw: Io.File.Writer = .initStreaming(.stdout(), io, &stdout_buf);
    const out = &stdout_fw.interface;
    defer out.flush() catch {};

    if (args.len < 2 or isAny(args[1], &.{ "help", "-h", "--help" })) {
        try out.writeAll(usage);
        return;
    }

    const cmd = args[1];
    if (std.mem.eql(u8, cmd, "new")) {
        if (args.len < 3) return fail(out, "il manque le numéro du jour");
        return newDay(io, arena, out, try parseDay(args[2]));
    }

    var opts: Options = .{};
    const run_all = std.mem.eql(u8, cmd, "all");
    if (!run_all) opts.day = parseDay(cmd) catch return fail(out, "commande ou jour invalide");

    var i: usize = 2;
    while (i < args.len) : (i += 1) {
        const a = args[i];
        if (isAny(a, &.{ "-e", "--example" })) {
            opts.kind = .example;
        } else if (isAny(a, &.{ "-i", "--input" })) {
            i += 1;
            if (i >= args.len) return fail(out, "--input attend un chemin");
            opts.input_path = args[i];
        } else if (!run_all and opts.part == null and (std.mem.eql(u8, a, "1") or std.mem.eql(u8, a, "2"))) {
            opts.part = @intCast(a[0] - '0');
        } else {
            return fail(out, "argument inconnu");
        }
    }

    if (run_all) {
        var total: Io.Duration = .zero;
        inline for (1..max_day + 1) |d| {
            if (@hasDecl(days, dayName(d))) {
                opts.day = d;
                total.nanoseconds += (try runDay(io, init.gpa, out, opts)).nanoseconds;
            }
        }
        try out.print("\nTotal : {f}\n", .{total});
    } else {
        _ = try runDay(io, init.gpa, out, opts);
    }
}

/// Dispatch runtime -> module comptime du jour.
fn runDay(io: Io, gpa: Allocator, out: *Io.Writer, opts: Options) !Io.Duration {
    inline for (1..max_day + 1) |d| {
        if (opts.day == d) {
            if (!@hasDecl(days, dayName(d))) break;
            return runModule(@field(days, dayName(d)), io, gpa, out, opts);
        }
    }
    try out.print("Jour {d} introuvable. Crée-le avec : aoc new {d} (puis relance zig build)\n", .{ opts.day, opts.day });
    return .zero;
}

fn runModule(comptime Day: type, io: Io, gpa: Allocator, out: *Io.Writer, opts: Options) !Io.Duration {
    var arena_state: std.heap.ArenaAllocator = .init(gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const input = if (opts.input_path) |p|
        utils.trim(try utils.readFile(io, arena, p))
    else
        try utils.readInput(io, arena, opts.day, opts.kind);

    try out.print("── Jour {d:0>2}{s} ──\n", .{ opts.day, if (opts.kind == .example) " (exemple)" else "" });

    var total: Io.Duration = .zero;
    inline for (.{ "part1", "part2" }, 1..) |fn_name, part| {
        if (opts.part == null or opts.part.? == part) {
            if (@hasDecl(Day, fn_name)) {
                const start: Io.Timestamp = .now(io, .awake);
                const result = try @field(Day, fn_name)(arena, input);
                const elapsed = start.untilNow(io, .awake);
                total.nanoseconds += elapsed.nanoseconds;
                try out.print("  Partie {d} : " ++ answerFmt(@TypeOf(result)) ++ "  ({f})\n", .{ part, result, elapsed });
            } else {
                try out.print("  Partie {d} : (non implémentée)\n", .{part});
            }
            try out.flush();
        }
    }
    return total;
}

fn answerFmt(comptime T: type) []const u8 {
    return switch (@typeInfo(T)) {
        .pointer => "{s}",
        .int, .comptime_int => "{d}",
        else => "{any}",
    };
}

fn dayName(comptime d: comptime_int) []const u8 {
    return std.fmt.comptimePrint("day{d:0>2}", .{d});
}

fn parseDay(s: []const u8) !u8 {
    const d = std.fmt.parseInt(u8, s, 10) catch return error.InvalidDay;
    if (d < 1 or d > max_day) return error.InvalidDay;
    return d;
}

fn isAny(s: []const u8, options: []const []const u8) bool {
    for (options) |o| if (std.mem.eql(u8, s, o)) return true;
    return false;
}

fn fail(out: *Io.Writer, msg: []const u8) !void {
    try out.print("Erreur : {s}\n\n" ++ usage, .{msg});
    try out.flush();
    std.process.exit(1);
}

fn newDay(io: Io, gpa: Allocator, out: *Io.Writer, day: u8) !void {
    const dir_path = try std.fmt.allocPrint(gpa, "src/day{d:0>2}", .{day});
    const cwd = Io.Dir.cwd();
    try cwd.createDirPath(io, dir_path);

    const files = [_]struct { name: []const u8, data: []const u8 }{
        .{ .name = "solution.zig", .data = template },
        .{ .name = "input.txt", .data = "" },
        .{ .name = "example.txt", .data = "" },
    };
    for (files) |f| {
        const path = try std.fmt.allocPrint(gpa, "{s}/{s}", .{ dir_path, f.name });
        cwd.writeFile(io, .{ .sub_path = path, .data = f.data, .flags = .{ .exclusive = true } }) catch |err| switch (err) {
            error.PathAlreadyExists => {
                try out.print("  existe déjà : {s}\n", .{path});
                continue;
            },
            else => return err,
        };
        try out.print("  créé : {s}\n", .{path});
    }
    try out.print("Jour {d} prêt. Colle ton input dans {s}/input.txt\n", .{ day, dir_path });
}

const template =
    \\const std = @import("std");
    \\const utils = @import("utils");
    \\
    \\pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    \\    _ = gpa;
    \\    var sum: u64 = 0;
    \\    var it = utils.lines(input);
    \\    while (it.next()) |line| {
    \\        _ = line;
    \\        sum += 0;
    \\    }
    \\    return sum;
    \\}
    \\
    \\pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    \\    _ = gpa;
    \\    _ = input;
    \\    return 0;
    \\}
    \\
    \\// Mets les réponses attendues de l'exemple ici (null = test ignoré).
    \\const example = utils.trim(@embedFile("example.txt"));
    \\const example_part1: ?u64 = null;
    \\const example_part2: ?u64 = null;
    \\
    \\test "part1 exemple" {
    \\    const expected = example_part1 orelse return error.SkipZigTest;
    \\    try std.testing.expectEqual(expected, try part1(std.testing.allocator, example));
    \\}
    \\
    \\test "part2 exemple" {
    \\    const expected = example_part2 orelse return error.SkipZigTest;
    \\    try std.testing.expectEqual(expected, try part2(std.testing.allocator, example));
    \\}
    \\
;
