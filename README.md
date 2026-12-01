# Advent of Code 2026 — Zig 0.17

## Structure

```
build.zig            découvre automatiquement src/dayXX/solution.zig
src/main.zig         CLI
src/utils.zig        lecture de fichiers + helpers (lines, blocks, tokens, parseInts, Grid)
src/dayXX/
  solution.zig       pub fn part1 / part2 (gpa, input) !T
  input.txt          ton input (gitignoré)
  example.txt        l'exemple de l'énoncé
```

## Utilisation

```sh
zig build run -- new 2        # crée src/day02/ depuis le template
zig build run -- 2            # parties 1 et 2 sur input.txt
zig build run -- 2 1 -e       # partie 1 sur example.txt
zig build run -- 2 -i foo.txt # input custom
zig build run -- all          # tous les jours
zig build test -Dday=2        # tests du jour 2 (réponses attendues dans solution.zig)
zig build -Doptimize=ReleaseFast run -- 2   # pour les jours lourds
```

Les parties peuvent retourner n'importe quel entier ou une chaîne (`[]const u8`).
L'allocateur passé est une arena libérée après chaque jour : pas besoin de `free`.
