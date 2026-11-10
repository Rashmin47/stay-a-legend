# PLAN.md: Stay a Legend build plan

Refs: `GD §n` = GAME_DESIGN.md section, `AS §n` = ART_STYLE.md section. Checklist lives in `TASKS.md`.

## 0. Assumptions (approve or correct)

Planning assumptions: solo dev plus AI agents, no hard deadline, desktop (macOS) first, a Web smoke build early, Android in Target.

| # | ASSUMPTION | Why |
|---|---|---|
| A1 | **Run structure:** MVP run = 3 days in Langtang. Target run = 7 days over 3 regions (Langtang 2, Annapurna 2, Khumbu 3). Each `RegionData` sets its own day count. | GD §8 does not say how 7 days map onto 5 regions |
| A2 | **Carry-over between days:** village belief x0.8, Proof x0.5. Perks stay for the whole run. | The rising Legend target (GD §9) only makes sense if belief accumulates |
| A3 | **Camera:** top-down 3/4 view (seen slightly from above). Image prompts use "top-down three-quarter view" instead of "side view". Parallax mountains appear only as a horizon band at the map's north edge and on menus. | AS §9 prompts say side view, but GD §1 says top-down |
| A4 | **Photo model:** notice >= 0.35 → Investigate; notice 1.0 → Alarmed → 0.5 s photo wind-up. If the Yeti is still visible when the shutter fires: Proof += 25 x `proof_power`. If it escaped: a "blurry photo" gives a small Legend bump (the funny backfire from GD §14). | Supports readable tension and the "mystery, never fact" pillar |
| A5 | **Proof sources:** completed photos, scientist clue inspections, and visitors noticing tracks (+4 x `proof_power`). Proof is written only by `GameState`. | Keeps one writer per number |
| A6 | **Legend decay (GD §2 vs §7):** villages lose belief at a rate tuned to about -1 Legend per 8 s while the region has 0 active clues, and about a quarter of that rate otherwise. | Reconciles the two rules |
| A7 | **Extra Resource classes:** `BalanceData` (global tuning numbers, GD §9) and `WaveData` (sub-resource of `RegionData`). Villages are nodes with `@export` fields, not Resources. | GD §9 says "keep all in Resources" |
| A8 | **Movement:** visitors follow `Path2D` trails and walk straight to points of interest. `NavigationAgent2D` is added only if they get stuck (risk R4). Ground is a hand-placed paper layout, not a TileMap. | Simplest working version first |
| A9 | **Fonts:** Baloo 2 (headings, rounded) and Mukta (body). Both are OFL-licensed and support Devanagari. | AS §7 |
| A10 | **Art delivery:** made per `ART_PROMPTS.md`. Raw originals live in `../stay-a-legend-art_source/`. `tools/cutout.py` produces 2x-height PNGs, displayed at scale 0.5. A missing asset gets a placeholder PNG at its final path (CLAUDE.md), so final art replaces it with no code changes. `assets/ASSETS.md` is the manifest. | Sharp on 1440p and Android screens; small files for Web |

## 1. Milestones (dependency order, each ends in a playtest)

| M | Name | Contains | Playtest at the end |
|---|---|---|---|
| M0 | Foundation | git, check script, test runner, project settings, autoload skeleton, Palette, input, BalanceData | Window opens, `tools/check.sh` is green |
| M1 | Yeti in the snow | movement modes, stamina, footprints, cover, erase, camera, juice | Sneak, sprint, hide and erase feel good with no enemies |
| M2 | Being seen | Trekker, trails, vision cone, notice bar, AI states, photo, Proof, game over, track noticing, spook, debug overlay, Web smoke export | A trekker can catch you; you can always tell why |
| M3 | Legend | clues, rumor graph, villages, carriers, Legend meter, mini-map | Plant a clue, watch the rumor reach the village and spread |
| M4 | A full day | RegionData and waves, day timer and sun, win/lose, summary, stat system, 3 perks, Photographer, Scientist | **MVP feature-complete:** play a 3-day run |
| M5 | MVP polish | theme and fonts, menus, audio and music, paper look, lights and snow, juice pass, tutorial, balance | **First external playtest** (GD §14 checklist) |
| M6 | Full cast | Hunter, Influencer | All 5 visitor types in one day |
| M7 | Regions | region intro and flow, Annapurna, Khumbu and weather, 7-day balance | Full Target run |
| M8 | Perks | all 10 perks | Perk choices feel different |
| M9 | Settings and i18n | settings, save, key remap, accessibility, Nepali | Play the whole game in Nepali |
| M10 | Platforms | touch controls, Android export, Web perf | Play on a phone and in a browser |
| M11 | Stretch: Finale | Mustang, drone crew boss, final region | Full 5-region run |
| M12 | Stretch: Meta | unlocks, daily challenge seed | Second run differs from the first |

**Target** = M6 to M10. **Stretch** = M11 to M12. Do not start Target work until the M5 playtest passes GD §14.

## 2. Project structure

```
res://
  autoload/        event_bus.gd  game_state.gd  rumor_system.gd  audio_manager.gd
  data/            balance_data.gd visitor_data.gd clue_data.gd perk_data.gd region_data.gd wave_data.gd
  content/         balance/default_balance.tres  visitors/*.tres  clues/*.tres  perks/*.tres  regions/*.tres
  scripts/core/    palette.gd (Palette)  stat.gd (Stat keys)  input_setup.gd
  scripts/rumor/   rumor_graph.gd (pure logic, unit-tested)
  scenes/main/     main.tscn/.gd           screen router: menu ↔ game ↔ game over
  scenes/game/     game.tscn/.gd  day_controller.gd  visitor_spawner.gd  tutorial.gd
  scenes/player/   yeti.tscn/.gd
  scenes/visitors/ visitor.tscn/.gd  vision_cone.gd
  scenes/world/    footprint_layer.gd  cover.tscn/.gd  clue.tscn/.gd  village.tscn/.gd  trail.gd
  scenes/regions/  region.gd  langtang.tscn  annapurna.tscn  khumbu.tscn  (mustang.tscn  summit.tscn)
  scenes/ui/       theme.tres hud minimap day_summary perk_select game_over main_menu pause_menu
                   settings region_intro touch_controls debug_overlay   (.tscn + .gd each)
  scenes/fx/       shake_camera.gd snow_puff.tscn snow_particles.tscn paper_grain.tscn horizon_parallax.tscn
  shaders/         paper_grain.gdshader  thermal.gdshader (stretch)
  assets/ASSETS.md (manifest)  SOURCES.md  art/{characters,visitors,props,tiles,clues,backgrounds,ui,_refs}  audio/{music,sfx,amb}  fonts/
  localization/    strings.csv (keys, en, ne)
  tests/           run_tests.gd  test_*.gd
tools/check.sh     headless import + run + tests; non-zero exit on any ERROR/WARNING
```

**game.tscn tree:** Game → WorldEnvironment, CanvasModulate (day tint), Region (instanced from `RegionData.scene`: ground, Covers, Villages, Trails, Entrances), FootprintLayer, Clues, Visitors, Yeti (+ ShakeCamera), DayController, VisitorSpawner, Tutorial, FX, UI (CanvasLayer: HUD, Minimap, PauseMenu, DebugOverlay).

**Physics layers:** 1 World, 2 Yeti, 3 Visitors, 4 Occluder (blocks sight), 5 Cover (hide zone), 6 Clue, 7 Village.

**Autoload duties:**
- `EventBus`: signals only, no state.
- `GameState`: run state, Proof, perks, stats, save. Sole writer of Proof.
- `RumorSystem`: village graph, belief, Legend. Sole writer of belief.
- `AudioManager`: SFX and music. Reacts to EventBus.

**Rule:** gameplay nodes emit facts on EventBus (`photo_taken`, `rumor_delivered`…). Autoloads turn facts into numbers. UI only listens.

## 3. Data model

### 3.1 Resources (all `class_name`, typed `@export`)
- **BalanceData** (A7):
  - Day: `day_length_s`=360, `dusk_at`=0.6, `night_at`=0.85.
  - Movement: `walk_speed`=160, `sneak_speed`=80, `sprint_speed`=280.
  - Stamina: `stamina_max`=100, `sprint_cost_per_s`=20, `stamina_regen_per_s`=15, `cover_regen_mult`=1.5.
  - Tracks: `stride_px`=28, `track_depth`={sneak 0.3, walk 0.6, sprint 1.0}, `track_lifetime_s`=30, `erase_time_s`=1.5, `erase_radius_px`=72.
  - Detection: `notice_time_s`=1.2, `notice_decay_per_s`=0.5, `investigate_at`=0.35, `photo_windup_s`=0.5, `close_detect_px`=48.
  - Proof and Legend: `proof_per_sighting`=25, `proof_per_track`=4, `proof_decay_every_s`=10, `legend_decay_every_s`=8, `legend_target_day1`=30, `legend_target_step`=8.
  - Rumor: `spread_rate`=0.02, `debunk_strength`=10, `overplant_threshold`=3, `overplant_falloff`=0.5.
  - Time of day: `dusk_vision_mult`=0.75, `night_believability_mult`=1.25.
  - Spook and noise: `spook_cost`=25, `spook_cooldown_s`=6, `spook_radius_px`=180, `sprint_noise_px`=160.
  - Carry-over: `carry_belief`=0.8, `carry_proof`=0.5.
- **VisitorData:**
  - From GD §6: `id: StringName`, `name_key`, `accent: Color`, `speed`, `vision_range`, `vision_angle_deg`, `curiosity` (0 to 1), `rumor_power`, `proof_power`, `skepticism` (0 to 1).
  - ASSUMPTION extras: `notice_time_mult`, `startle` (0 to 1).
  - Behavior flags: `inspects_clues`, `follows_tracks`, `wanders_off_trail`, `films_constantly`, `ignores_cover`.
- **ClueData:** `id`, `name_key`, `icon`, `blur`, `believability`, `proof_risk` (Proof at full clarity), `legend_gain`, `lifetime_s`, `stamina_cost`, `cooldown_s`, `heard_radius_px` (howl: noticed by sound, not sight; 0 = sight only).
- **PerkData:** `id`, `name_key`, `desc_key`, `icon`, `modifiers: Dictionary[StringName, float]` (key in `Stat`; multiplies the base value unless the key ends in `_add`), `flags: Array[StringName]` (behavior perks), `max_stacks`=1, `unlocked_by_default`=true.
- **RegionData:** `id`, `name_key`, `days`, `scene: PackedScene`, `waves: Array[WaveData]`, `legend_target_offset`, `day_tint: Gradient`, `weather: StringName`, `music_id`.
- **WaveData:** `time_s`, `visitor: VisitorData`, `count`, `spacing_s`, `entrance: int`.
- **Village node exports:** `village_id: StringName`, `weight: float`, `neighbors: Array[NodePath]`.

### 3.2 EventBus signals
| Group | Signals |
|---|---|
| Yeti | `move_mode_changed(mode: int)` · `stamina_changed(value: float, max_value: float)` · `hide_changed(hidden: bool)` · `footprint_placed(pos: Vector2, depth: float)` · `tracks_erased(count: int, pos: Vector2)` · `noise_made(pos: Vector2, radius: float)` · `spook_used(pos: Vector2, radius: float)` |
| Clues | `clue_planted(data: ClueData, pos: Vector2)` · `clue_expired(data: ClueData, pos: Vector2)` · `clue_inspected(data: ClueData, visitor: Node2D, proof: float)` · `active_clues_changed(count: int)` |
| Visitors | `visitor_spawned(visitor: Node2D)` · `visitor_left(visitor: Node2D)` · `visitor_state_changed(visitor: Node2D, state: int)` · `visitor_noticed(visitor: Node2D, kind: StringName, pos: Vector2)` (kind: yeti/track/clue/noise) · `photo_taken(visitor: Node2D, caught: bool, pos: Vector2)` · `rumor_delivered(village_id: StringName, amount: float)` |
| Meters | `proof_changed(value: float, delta: float, source: StringName)` · `legend_changed(value: float)` · `belief_changed(village_id: StringName, belief: float)` · `rumor_flow(from_id: StringName, to_id: StringName, amount: float)` |
| Day / run | `day_started(day: int, region: RegionData)` · `day_progress(t: float)` · `day_phase_changed(phase: int)` · `day_ended(won: bool, summary: Dictionary)` · `run_ended(won: bool, reason: StringName)` · `perk_chosen(perk: PerkData)` |
| UI / FX | `shake_requested(strength: float, duration: float)` · `tutorial_step(step: int, text_key: StringName)` · `pause_toggled(paused: bool)` · `settings_changed()` |

## 4. Technical design of the hard systems

### 4.1 Stealth detection (vision cone and notice bar)
- **Timer, not `_process`:** each visitor has a 0.1 s Timer that calls `_scan()`. Movement runs in `_physics_process`.
- **Visibility:**
  - `range = vision_range x phase_mult x weather_mult`.
  - The Yeti is a candidate when it is within `range` and within `vision_angle/2`, and a ray toward it (mask: Occluder) hits nothing.
  - A hidden Yeti (inside Cover) is only visible within `close_detect_px`, unless the visitor has `ignores_cover`.
  - The vision test is a static function, unit-tested in `tests/test_vision.gd`.
- **Exposure per scan:** `lerp(1.6, 0.6, dist/range) x mode_mult (sneak 0.6, walk 1, sprint 1.4) x Stat.VISIBILITY`.
- **Notice fill:** `notice += exposure x 0.1 / (notice_time_s x notice_time_mult)`. When the Yeti is not seen, notice falls by `notice_decay_per_s`.
- **FSM in `visitor.gd`** (enum, one `match`; per-type differences come from VisitorData flags, not subclasses):
  - `WALK_TRAIL` → at 0.35 `INVESTIGATE` (walk to the last seen position, show a "?" badge).
  - At 1.0 → `ALARMED` → `PHOTOGRAPH`: cone turns red, beep, 0.5 s wind-up. Re-scan at the shutter (A4) → `photo_taken`. Notice then resets to 0.5 and the visitor returns to the trail or goes to `LEAVE`.
  - Visitors notice tracks and clues during the same scan through `FootprintLayer.get_in_cone()` and the "clues" group. This feeds the same notice bar, but only fills it to Investigate.
- **Noise:** `noise_made` turns visitors within the radius toward the source and adds 0.3 notice.
- **Spook:** visitors within the radius are pushed away. With probability `startle`, the visitor flees to the nearest exit.
- **Visuals:** the cone is a `Polygon2D` built once from the data. Color lerps from Amber to Red with notice. Opacity comes from settings. Badges are ? and ! shapes (colorblind-safe).

### 4.2 Rumor network
- **`RumorGraph` (RefCounted, no nodes):** belief per id, weights, edges.
  - `add_belief(id, amount)` clamps to 0 to 100.
  - `tick(dt, clues_active)` runs **non-conserving spread**: for each edge, the lower node gains `spread_rate x (b_high - b_low) x dt`. Then decay (A6).
  - `legend() = Σ w·b / Σ w`.
  - Fully unit-tested headless.
- **`RumorSystem` autoload:**
  - Villages register in `_ready`. The graph is built from the `neighbors` exports. MVP uses 3 villages in a line, then extra edges as data only.
  - A 0.5 s Timer ticks the graph and emits `belief_changed`, `legend_changed`, and a throttled `rumor_flow` (for mini-map pulses).
- **Delivery (carrier reaches a village Area2D):**
  - Amount = `legend_gain x believability x rumor_power x (1 - 0.5 x skepticism) x overplant_mult x night_mult`.
  - `overplant_mult = 1 / (1 + falloff x max(0, active - threshold))`.
  - Scientists deliver `-skepticism x debunk_strength`.
- **Village look:** `PointLight2D` energy = `lerp(0.2, 1.2, belief/100)`, plus a pulse tween on delivery.

### 4.3 Clue system
- **Planting:** Yeti presses Q to plant the selected clue (Tab cycles; mobile uses a long-press on the Clue button). This checks stamina and cooldown and spawns `clue.tscn` (Area2D, layer Clue, group "clues").
- **Fading:** alpha fades over `lifetime_s`, then `clue_expired`. `RumorSystem` tracks the active count per region.
- **Being noticed:**
  - Seen in a cone (`range x 0.8`), or heard if within `heard_radius_px`.
  - Clearer clues are noticed faster: `notice_time x (0.5 + blur)`.
  - The visitor then walks to the clue.
- **Arrival:**
  - Visitors with `inspects_clues`: inspect for 2 s. Proof += `proof_risk x (1 - blur) x proof_power`, the clue is removed, and the visitor becomes a debunker.
  - Everyone else becomes a carrier, keeping the strongest clue values seen.
- **Overplanting** is applied at delivery time, so the HUD can preview the current multiplier.

### 4.4 Day loop
- **DayController** (in game.tscn; not an autoload): `INTRO → PLAYING → ENDING`.
  - A one-shot Timer runs for `day_length_s`.
  - A 1 s Timer emits `day_progress(t)` and a phase change at `dusk_at`/`night_at`. CanvasModulate samples `RegionData.day_tint`.
- **End of day:** win if `legend >= target(day)` and Proof < 100 → summary → perk select → `GameState.next_day()` (carry-over A2) → **reload game.tscn**. A fresh scene each day avoids reset bugs.
- **Proof reaching 100** at any moment → `run_ended(false)` → game over.
- **Run complete:** after the last day of the last region.
- **VisitorSpawner** reads `RegionData.waves` and spawns at `Entrances/Marker2D[i]`.

### 4.5 Perks
- `Stat` holds the key constants (`STAMINA_MAX`, `ERASE_TIME`, `TRACK_DEPTH`, `VISIBILITY`, `SPOOK_RADIUS`, `SPREAD_RATE`…).
- `GameState.get_stat(key, base) -> float` applies every active perk's modifiers. Scripts always read tuned values through it; **never cache them across days**.
- Behavior perks (Snow Cloak, Fur Shedding, Misty Breath) use `flags`. Systems check `GameState.has_flag(&"snow_cloak")`.
- **Offer:** 3 perks drawn from unlocked, not-maxed perks with a `RandomNumberGenerator` seeded by `run_seed + day` (the Stretch daily seed reuses this).
- **MVP perks:** Light Paws (`TRACK_DEPTH` x0.5), Long Lungs (`STAMINA_MAX_add` +40, `STAMINA_REGEN` x1.3), Snow Brush (`ERASE_TIME` x0.5).

### 4.6 Supporting rules
- **Placeholders:** sprites always load the path listed in `assets/ASSETS.md`. For a missing asset, create a placeholder PNG with `tools/placeholder.py`. Audio: a missing file is silent.
- **Text:** all UI text goes through `tr("KEY")` from the first HUD task on. `strings.csv` has an empty `ne` column until M9.
- **Input:** actions are registered in code (`InputSetup.ensure_actions()`), so remapping and saving work later without hand-editing project.godot.
- **Pause:** `get_tree().paused`. UI and router nodes use `PROCESS_MODE_ALWAYS`.

## 5. Top 8 risks

| # | Risk | How the plan reduces it |
|---|---|---|
| R1 | AI agents write Godot 3 syntax or break scenes | CLAUDE.md rules. `tools/check.sh` runs import, run and tests, and loads every script and scene, so broken references fail. One commit per task for easy rollback |
| R2 | Stealth feels unfair | Investigate state before Alarmed, 0.5 s wind-up, visible cones and badges, every number in BalanceData, F3 debug overlay showing why |
| R3 | Rumor system is opaque or buggy | Pure `RumorGraph` with unit tests first, linear 3 villages before a full graph, mini-map plus debug numbers, single writer |
| R4 | Visitor movement gets stuck on props | Trails avoid props by design. Investigate targets are limited to 300 px; give up after 4 s. Add `NavigationAgent2D` only if the M2 playtest shows sticking |
| R5 | The fun is not found until late | Core loop (M1 to M3) before the day loop. A playtest gate at every milestone. GD §14 checked at M5 before any Target work |
| R6 | Web or Android performance (Compatibility renderer: lights, particles, glow) | Web smoke export at the end of M2. 10 Hz scans, footprint pool capped at 300, light count budget. CPUParticles fallback flag |
| R7 | Art inconsistency, perspective mismatch, late art | A3 view fix, placeholders that match the exact size and pivot, an asset table with filenames per milestone, drop-in loading (A10) |
| R8 | Localization and mobile retrofit pain | `tr()` and code-defined input actions from day one. Devanagari fonts chosen in M5. Touch maps onto the same actions |

## 6. Agent workflow (summary; details in TASKS.md header)
- **Claude Code** handles STRONG tasks on the critical path. **opencode** handles CHEAP tasks marked ∥ in parallel. Use a separate git worktree per agent; never two agents on the same file.
- Every task: read only the listed files and the cited sections → implement → `tools/check.sh` → playtest steps → tick → commit.
- **Locked files** (one agent at a time): `project.godot`, `scenes/game/game.tscn`, `autoload/*`.
