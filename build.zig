const std = @import("std");

/// Nombre maximum de jours scannés (AoC 2025+ = 12 jours, on garde de la marge).
const max_day = 25;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const day_filter = b.option(u8, "day", "Limite `zig build test` à un seul jour");

    const test_step = b.step("test", "Lance les tests (utils + jours, filtrable avec -Dday=N)");

    // Module partagé : lecture de fichiers + helpers de parsing.
    const utils = b.addModule("utils", .{
        .root_source_file = b.path("src/utils.zig"),
        .target = target,
        .optimize = optimize,
    });
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .name = "utils", .root_module = utils })).step);

    // Découverte automatique des jours : src/dayXX/solution.zig.
    // On génère `days.zig` qui ré-exporte chaque jour trouvé.
    var registry: std.ArrayList(u8) = .empty;
    var day_mods: std.ArrayList(struct { name: []const u8, mod: *std.Build.Module }) = .empty;
    registry.appendSlice(b.allocator, "// Généré par build.zig, ne pas éditer.\n") catch @panic("OOM");

    // Zig met en cache la phase de configuration : sans ces déclarations,
    // un nouveau dossier dayXX ne serait jamais détecté.
    b.dependOnDirectoryContents(b.path("src"));

    var day: u8 = 1;
    while (day <= max_day) : (day += 1) {
        const name = b.fmt("day{d:0>2}", .{day});
        const path = b.fmt("src/{s}/solution.zig", .{name});
        b.root.access(b.graph.io, b.fmt("src/{s}", .{name}), .{}) catch continue;
        // Le dossier existe : on surveille aussi son contenu (solution.zig ajouté/supprimé).
        b.dependOnDirectoryContents(b.path(b.fmt("src/{s}", .{name})));
        b.root.access(b.graph.io, path, .{}) catch continue;

        const day_mod = b.createModule(.{
            .root_source_file = b.path(path),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "utils", .module = utils }},
        });
        day_mods.append(b.allocator, .{ .name = name, .mod = day_mod }) catch @panic("OOM");
        registry.print(b.allocator, "pub const {s} = @import(\"{s}\");\n", .{ name, name }) catch @panic("OOM");

        if (day_filter == null or day_filter.? == day) {
            const t = b.addTest(.{ .name = name, .root_module = day_mod });
            test_step.dependOn(&b.addRunArtifact(t).step);
        }
    }

    const days_mod = b.createModule(.{
        .root_source_file = b.addWriteFiles().add("days.zig", registry.items),
    });
    for (day_mods.items) |d| days_mod.addImport(d.name, d.mod);

    const exe = b.addExecutable(.{
        .name = "aoc",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "utils", .module = utils },
                .{ .name = "days", .module = days_mod },
            },
        }),
    });
    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    b.step("run", "Lance la CLI (ex: zig build run -- 1)").dependOn(&run_cmd.step);
}
