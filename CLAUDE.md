# CLAUDE.md: Stay a Legend (Godot 4, GDScript)

Copy to `AGENTS.md` too if your tool uses that name. Keep this file short; details live in other files.

## Project

2D top-down stealth game. Player is a Yeti who must avoid Proof of existence while keeping Legend alive.
Docs (read only the section you need, never the whole file by default):

- `GAME_DESIGN.md`: rules, systems, numbers
- `ART_STYLE.md`: palette, sizes, effects
- `PLAN.md` / `TASKS.md`: current plan and checklist

## Godot 4 only (most common AI mistakes)

- `@onready`, `@export`, `await`, `CharacterBody2D` with `velocity` and `move_and_slide()`.
- Signals: `node.signal_name.connect(callable)`. Tweens: `create_tween()`.
- `TileMapLayer`, not old `TileMap` layers.
- Static typing everywhere. `class_name` on reusable scripts and Resources.
- Style: `snake_case` vars and funcs, `PascalCase` classes and nodes, `UPPER_SNAKE` constants.

## Architecture

Renderer: Compatibility (OpenGL). Targets: desktop, Android, Web. Do not use Forward+/Mobile-only features (compute shaders, volumetric fog, SDFGI, 2D MSAA, CompositorEffects).
Assets: read assets/ASSETS.md for what exists. Do not open image files unless I ask. Never edit .import files or anything in .godot/. Use paths from the manifest (res://assets/...). If an asset is missing, create a placeholder (simple colored shape) at the final filename so the real art can replace it later without code changes.

- One scene, one job. Signals up, calls down.
- Global events through `EventBus` autoload. Allowed autoloads: `GameState`, `EventBus`, `RumorSystem`, `AudioManager`. Ask before adding more.
- Game data in **Resources** (`VisitorData`, `PerkData`, `ClueData`, `RegionData`). No hard-coded stats in scene scripts.
- Tunable numbers via `@export` or Resources. Prefer timers and signals over `_process`.
- Colors only from `ART_STYLE.md`. Put them in one `Palette` constants file.

## Safety

- Never touch `.godot/` or `.import` files. Never delete files unless asked.
- Hand-edit `.tscn` only for small changes. Otherwise build nodes in code or tell me what to do in the editor.
- When moving or renaming files, update all references and tell me.

## Verify before saying done

```
tools/check.sh
```

(Imports, runs the main scene headless, loads every script/scene/resource, runs `tests/test_*.gd`. Exits 1 on any error or warning.)

Fix every error and warning you introduced. If you cannot run it, say so and list manual tests.

## Token discipline

- Work on **one task** from `TASKS.md` at a time. Name the files you will touch before editing.
- Do not explore the whole project. Read only the files the task needs.
- Edit only the relevant functions. Do not rewrite whole files or reformat unrelated code.
- Do not paste large file contents back to me. Summarize in 3 lines.
- Prefer headless error checks and MCP debug output to screenshots.
- Before a big change, give a 3 to 6 bullet plan and wait.
- Ask one short question if the spec is ambiguous. Do not guess on design.

## After each task

1. What changed (2 to 4 lines).
2. **How to test it in the game** (exact steps and expected result).
3. Tick the task in `TASKS.md`.
4. Suggest a commit message.

## Feel rules

Every player action gets feedback: sound, particle, tween, or shake. Keep visuals consistent with `ART_STYLE.md`.

## Out of scope

Multiplayer, 3D, procedural terrain, online features, extra autoloads.
