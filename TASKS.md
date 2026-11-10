# TASKS.md: Stay a Legend

Design refs: `GD §n` = GAME_DESIGN.md, `AS §n` = ART_STYLE.md, `P §n` = PLAN.md.

## How to run tasks (agents)

**Tags**
- **STRONG**: Claude Code (Opus). Hard logic, critical path.
- **CHEAP**: opencode with a cheaper model. Data, UI, simple edits.
- **∥**: no file overlap with the previous task, so it can run at the same time in a second agent or worktree.
- **✋**: a step you do in the Godot editor or on a device.

**Session prompt (paste per task, fresh session each time):**
> Do task Txx from TASKS.md. Read CLAUDE.md, the task, the PLAN.md sections it cites, and only the files it lists. Name the files you will touch, implement, run `tools/check.sh` until it is clean, then follow "After each task" in CLAUDE.md.

**Rules**
1. One task = one commit: `git add -A && git commit -m "Txx: …"`. If a task goes wrong, `git reset --hard` and retry with a sharper prompt.
2. **Parallel work:** `git worktree add ../sal-b -b lane-b`. opencode works there on ∥ tasks; merge into main after `check.sh` is green.
3. **Locked files** (one agent at a time): `project.godot`, `scenes/game/game.tscn`, `autoload/*`.
4. **Cross-review** after each STRONG task: ask opencode to "review the last commit against CLAUDE.md rules; list problems only". At each milestone end, run `/code-review` in Claude Code.
5. **Pull data tasks forward:** T12, T21, T23, T28, T33 do not depend on gameplay code. opencode can do them during M1 while Claude does the critical path.

Acceptance format: "Run (F5), do X, expect Y". Every task also requires `tools/check.sh` to exit 0.

## Lanes (who does what, in order)

opencode needs T01 first: it creates `AGENTS.md` and the git repo.

| Step | Claude Code (main folder) | opencode (worktree `../sal-opencode`) | Start opencode when |
|---|---|---|---|
| 1 | T01 Tooling | (wait) | — |
| 2 | (wait) | T02 Settings and Palette | T01 committed |
| 3 | T03 EventBus and GameState | T12 VisitorData, T21 ClueData, T33 PerkData (data only) | T02 merged |
| 4 | T05 Yeti movement | T04 Input and BalanceData | T03 merged |
| 5 | T08 Footprints | T06 Langtang greybox | T05 merged |
| 6 | T23 RumorGraph (pure logic) | T07 → T09 → T10 → T11, one commit each | T08 merged |
| 7 | T13 → T18 (visitor AI, Proof) | T19 Debug overlay, then T28 RegionData | T11 merged |

Merge opencode's branch into main after each green `check.sh`: `git merge opencode`.

---

## M0 Foundation

- [x] **T01 Tooling and agent setup** · STRONG
  - Files: `tools/check.sh`, `tests/run_tests.gd`, `AGENTS.md` (symlink to CLAUDE.md), `CLAUDE.md` (verify command only)
  - Do:
    - `git init`.
    - check.sh: `GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}`. Runs `--headless --import`, then `--headless --quit`, then `-s res://tests/run_tests.gd`. Exits 1 on any `ERROR`, `WARNING` or `Parse Error`.
    - run_tests: loads every `.gd`, `.tscn` and `.tres`, then runs `func test_*()` in `tests/test_*.gd`.
    - Point CLAUDE.md's verify command at `tools/check.sh`.
  - Test: `tools/check.sh` prints a summary and exits 0. Add a syntax error to a temp script and it exits 1.
- [x] **T02 Project settings, main scene, Palette** · CHEAP
  - Files: `project.godot`, `scenes/main/main.tscn`, `scenes/main/main.gd`, `scripts/core/palette.gd`
  - Do: 1280x720 viewport, `canvas_items` stretch with `keep` aspect, Linear texture filter, physics layer names (P §2), Night Blue clear color, main scene. Palette holds the AS §2 colors as constants.
  - Test: Run → Night Blue 1280x720 window that letterboxes on resize.
- [x] **T03 EventBus and GameState skeleton** · STRONG
  - Files: `autoload/event_bus.gd`, `autoload/game_state.gd`, `project.godot`
  - Do: all signals from P §3.2 with typed parameters. GameState gets its fields plus `add_proof()` and `get_stat()` stubs. Register both autoloads.
  - Test: Run → no errors. check.sh lists both autoload scripts as loaded.
- [x] **T04 Input actions and BalanceData** · CHEAP
  - Files: `scripts/core/input_setup.gd`, `data/balance_data.gd`, `content/balance/default_balance.tres`, `autoload/game_state.gd`
  - Do: register `move_*`, `sneak`, `sprint`, `erase`, `plant_clue`, `cycle_clue`, `spook`, `pause` in code. BalanceData fields and defaults from P §3.1.
  - Test: Run with `--verbose` → "InputSetup: 11 actions". The .tres opens in the Inspector with all fields.

## M1 Yeti in the snow
- [x] **T05 Game scene and Yeti movement** · STRONG
  - Files: `scenes/game/game.tscn`, `scenes/game/game.gd`, `scenes/player/yeti.tscn`, `scenes/player/yeti.gd` (plus a 1-line edit in main.gd)
  - Do: CharacterBody2D with walk, sneak (Shift) and sprint (Space) speeds from BalanceData. Placeholder: Yeti Fur blob with Outline Ink. Smoothed Camera2D.
  - Test: Run → WASD moves the blob; Shift is slow, Space is fast; the camera follows smoothly.
- [ ] **T06 Langtang greybox map** · CHEAP ✋
  - Files: `scenes/regions/region.gd`, `scenes/regions/langtang.tscn`, `scenes/game/game.gd`
  - Do: 2560x1440 snow ground, boundary walls, camera limits from region bounds, and `Entrances`, `Trails`, `Villages`, `Covers` holder nodes.
  - Test: Walk to every edge → you are blocked and the camera stops at the border.
- [ ] **T07 Stamina and HUD v1** · CHEAP
  - Files: `scenes/player/yeti.gd`, `scenes/ui/hud.tscn`, `scenes/ui/hud.gd`, `localization/strings.csv`
  - Do: GD §9 stamina rules and `stamina_changed`. Glacier Blue bar with an icon shape. All HUD text through `tr()`.
  - Test: Hold Space 5 s → the bar empties and sprint stops. Stand still → it refills in about 7 s.
- [ ] **T08 Footprints** · STRONG
  - Files: `scenes/world/footprint_layer.gd`, `scenes/game/game.tscn`, `scenes/player/yeti.gd`
  - Do: pooled stamps (cap 300), a stamp every `stride_px`, depth by mode, fade over the lifetime. Add `get_in_radius()` and `get_in_cone()`.
  - Test: Walk → light prints. Shift → faint prints. Space → dark prints. All fade over 20 to 40 s.
- [ ] **T09 Cover and hiding** · CHEAP
  - Files: `scenes/world/cover.tscn`, `scenes/world/cover.gd`, `scenes/player/yeti.gd`, `scenes/regions/langtang.tscn`
  - Do: Area2D hide zone (layer Cover) plus an optional Occluder body. Yeti `hidden` flag, 50% alpha, `hide_changed`, 1.5x regen.
  - Test: Enter a rock → the Yeti fades with a wobble tween and stamina regenerates faster. Leave → back to normal.
- [ ] **T10 Erase tracks** · CHEAP
  - Files: `scenes/player/yeti.gd`, `scenes/world/footprint_layer.gd`
  - Do: hold E for `erase_time_s` with a progress ring. Moving cancels it. Prints within 72 px are cleared with a puff; emits `tracks_erased`.
  - Test: Stand on prints and hold E → the ring fills and the prints vanish. Release early → nothing is erased.
- [ ] **T11 Shake camera and Yeti juice** · CHEAP
  - Files: `scenes/fx/shake_camera.gd`, `scenes/fx/snow_puff.tscn`, `scenes/player/yeti.gd`, `scenes/game/game.tscn`
  - Test: F9 (debug builds only) → shake. Sprinting → snow puffs. Changing mode → squash-stretch tween.
- [ ] **M1 PLAYTEST:** 3 minutes of free roaming. Do sneaking, hiding and erasing feel good? Note anything off in PLAN.md.

## M2 Being seen
- [ ] **T12 VisitorData and Trekker** · CHEAP ∥
  - Files: `data/visitor_data.gd`, `content/visitors/trekker.tres`
  - Test: check.sh passes. trekker.tres uses the GD §9 numbers (220 px, 70°).
- [ ] **T13 Trails and walking visitor** · STRONG
  - Files: `scenes/world/trail.gd`, `scenes/visitors/visitor.tscn`, `scenes/visitors/visitor.gd`, `scenes/regions/langtang.tscn`
  - Do: Path2D trail, `WALK_TRAIL` and `LEAVE` states. F2 (debug) spawns a trekker on trail 0.
  - Test: F2 → an orange placeholder walks the trail and despawns at the exit.
- [ ] **T14 Vision cone and notice bar** · STRONG
  - Files: `scenes/visitors/vision_cone.gd`, `scenes/visitors/visitor.gd`, `tests/test_vision.gd`
  - Do: P §4.1 visibility, exposure, cone visual and ?/! badge.
  - Test: Stand close in the cone → the bar fills in about 1 s. Step behind a rock → it drains. Sneaking fills it more slowly. The cone turns redder as notice rises.
- [ ] **T15 Visitor states and photo** · STRONG
  - Files: `scenes/visitors/visitor.gd`
  - Do: P §4.1 FSM, wind-up, `photo_taken(caught)`, investigate give-up after 4 s.
  - Test: Get spotted → "?" and the visitor walks to you → "!" and a beep. Escape during the wind-up → "blurry" pop. Stay put → white flash.
- [ ] **T16 Proof meter and game over** · STRONG
  - Files: `autoload/game_state.gd`, `scenes/ui/hud.gd`, `scenes/ui/game_over.tscn`, `scenes/ui/game_over.gd`
  - Do: GameState listens to `photo_taken`. Proof decays 1 per 10 s while unseen. Red bar with a camera icon. `run_ended` → game over panel.
  - Test: Get photographed 4 times → Proof reaches 100 → Game Over. R restarts. Hide for 10 s → Proof goes down by 1.
- [ ] **T17 Visitors notice tracks** · STRONG
  - Files: `scenes/visitors/visitor.gd`, `scenes/world/footprint_layer.gd`, `autoload/game_state.gd`
  - Test: Sprint across the trail ahead of a trekker → it stops at the prints with "?" and Proof goes up by about 4. Erase them first → it walks past.
- [ ] **T18 Noise and spook** · STRONG
  - Files: `scenes/player/yeti.gd`, `scenes/visitors/visitor.gd`, `scenes/fx/spook_wave.tscn`
  - Test:
    - Sprint near a visitor → it turns toward you.
    - Press R → ring and shake; the visitor flees or turns away; stamina -25.
    - Press R again → "not ready" wobble for 6 s.
- [ ] **T19 Debug overlay** · CHEAP ∥
  - Files: `scenes/ui/debug_overlay.tscn`, `scenes/ui/debug_overlay.gd`, `scenes/game/game.tscn`
  - Test: F3 toggles per-visitor notice % and state plus the last 5 Proof sources.
- [ ] **T20 Web smoke export** · CHEAP ✋
  - Files: `export_presets.cfg`
  - Do: ✋ install export templates. Web preset without threads.
  - Test: Export → serve `build/web` locally → the game plays in the browser at 50+ fps.
- [ ] **M2 PLAYTEST:** Can you always tell why you were caught? Tune the BalanceData numbers.

## M3 Legend
- [ ] **T21 ClueData and 3 clues** · CHEAP ∥
  - Files: `data/clue_data.gd`, `content/clues/fur.tres`, `content/clues/footprint.tres`, `content/clues/howl.tres`
  - Test: Fur is blurry and low risk. Footprint is clear and high risk. Howl has `heard_radius_px` 300 and `proof_risk` 0.
- [ ] **T22 Plant clue** · STRONG
  - Files: `scenes/world/clue.tscn`, `scenes/world/clue.gd`, `scenes/player/yeti.gd`, `scenes/ui/hud.gd`
  - Test: Tab cycles the HUD clue icon. Q plants with a poof and stamina drops. Q during cooldown → "no" wobble. The clue fades at the end of its lifetime.
- [ ] **T23 RumorGraph logic and tests** · STRONG ∥
  - Files: `scripts/rumor/rumor_graph.gd`, `tests/test_rumor_graph.gd`
  - Test: check.sh runs the tests (spread, decay with and without clues, weighted Legend, clamping) and they pass.
- [ ] **T24 RumorSystem and villages** · STRONG ✋
  - Files: `autoload/rumor_system.gd`, `scenes/world/village.tscn`, `scenes/world/village.gd`, `project.godot`
  - Do: ✋ place 3 village instances in langtang in a line (A–B–C) and set their ids and neighbors.
  - Test: F4 (debug) adds 20 belief to A → A glows, then B and C warm up over about 30 s.
- [ ] **T25 Rumor carriers** · STRONG
  - Files: `scenes/visitors/visitor.gd`, `scenes/world/clue.gd`, `autoload/rumor_system.gd`
  - Test:
    - Plant fur by the trail → the trekker detours to it, then reaches a tea house → the village pulses and Legend rises.
    - Plant 5 clues → F3 shows the overplant multiplier below 1.
- [ ] **T26 Legend bar and decay** · CHEAP
  - Files: `scenes/ui/hud.gd`, `scenes/ui/hud.tscn`, `autoload/game_state.gd`
  - Test: Gold Legend bar with a star icon. With 0 clues it drops about 1 per 8 s.
- [ ] **T27 Mini-map** · CHEAP
  - Files: `scenes/ui/minimap.tscn`, `scenes/ui/minimap.gd`, `scenes/ui/hud.tscn`
  - Test: Top-right paper map: amber dots sized by belief, edges between them, gold pulses along edges when belief spreads, a Yeti dot.
- [ ] **M3 PLAYTEST:** Is "plant → spread → glow" readable without explanation?

## M4 A full day (MVP feature-complete)
- [ ] **T28 RegionData, WaveData, Langtang data** · CHEAP ∥
  - Files: `data/region_data.gd`, `data/wave_data.gd`, `content/regions/langtang.tres`
  - Test: check.sh passes. langtang.tres references langtang.tscn and 4 trekker waves.
- [ ] **T29 Day controller and sun** · STRONG
  - Files: `scenes/game/day_controller.gd`, `scenes/game/game.tscn`, `scenes/ui/hud.gd`
  - Test: Set `day_length_s` to 60 → the sun crosses the HUD; dusk tint at 36 s with shorter cones; night at 51 s.
- [ ] **T30 Wave spawner** · CHEAP
  - Files: `scenes/game/visitor_spawner.gd`, `scenes/game/game.tscn`
  - Test: Visitors appear at the times and entrances listed in langtang.tres.
- [ ] **T31 Day end and summary** · CHEAP
  - Files: `scenes/game/day_controller.gd`, `scenes/ui/day_summary.tscn`, `scenes/ui/day_summary.gd`, `autoload/game_state.gd`
  - Test:
    - Survive with Legend at or above target → summary shows Proof, Legend vs target, photos dodged and clues planted.
    - Finish below target → "The legend faded" screen.
- [ ] **T32 Stat system** · STRONG
  - Files: `scripts/core/stat.gd`, `autoload/game_state.gd`, `scenes/player/yeti.gd`, `scenes/world/footprint_layer.gd`
  - Test: A unit test in run_tests: a fake perk with ERASE_TIME x0.5 makes `get_stat` return 0.75. The game plays the same as before.
- [ ] **T33 PerkData and 3 MVP perks** · CHEAP ∥
  - Files: `data/perk_data.gd`, `content/perks/light_paws.tres`, `content/perks/long_lungs.tres`, `content/perks/snow_brush.tres`
  - Test: check.sh passes. Modifiers match P §4.5.
- [ ] **T34 Perk select, next day, run end** · CHEAP
  - Files: `scenes/ui/perk_select.tscn`, `scenes/ui/perk_select.gd`, `scenes/game/day_controller.gd`, `autoload/game_state.gd`
  - Test:
    - After the summary, 3 cards appear. Pick Snow Brush → the next day erasing takes about 0.75 s, and belief and Proof carry over (A2).
    - After day 3 → "Run complete".
- [ ] **T35 Photographer** · STRONG
  - Files: `content/visitors/photographer.tres`, `scenes/visitors/visitor.gd`
  - Test: F2 cycles visitor types. The teal visitor leaves the trail for photo spots, with a long narrow cone (420 px, 40°).
- [ ] **T36 Scientist** · STRONG
  - Files: `content/visitors/scientist.tres`, `scenes/visitors/visitor.gd`, `autoload/rumor_system.gd`
  - Test:
    - The scientist walks to a footprint clue, inspects it for 2 s (magnifier badge) → Proof rises and the clue is gone.
    - At a village → its belief drops and its mini-map dot shrinks.
- [ ] **T37 Langtang waves and balance pass 1** · CHEAP
  - Files: `content/regions/langtang.tres`, `content/balance/default_balance.tres`
  - Test: Play 3 days. Day 1 is winnable first try with care. Day 3 needs clues and erasing.
- [ ] **M4 PLAYTEST:** Full 3-day run. Does it give a "one more day" feeling?

## M5 MVP polish (first external playtest)
- [ ] **T38 Theme and fonts** · CHEAP ∥
  - Files: `scenes/ui/theme.tres`, `assets/fonts/*`, `project.godot`
  - Test: Panels and bars match AS §7. The Nepali sample string in the debug overlay renders correctly.
- [ ] **T39 Main menu, pause, router** · CHEAP
  - Files: `scenes/main/main.gd`, `scenes/ui/main_menu.tscn`/`.gd`, `scenes/ui/pause_menu.tscn`/`.gd`
  - Test: Menu → Play → day. Esc pauses and the world freezes. Quit to menu works.
- [ ] **T40 AudioManager and SFX hooks** · CHEAP
  - Files: `autoload/audio_manager.gd`, `default_bus_layout.tres`, `project.godot`
  - Test: With the M1 to M4 SFX in place, each action plays its sound. Missing files stay silent with no errors.
- [ ] **T41 Adaptive music** · CHEAP
  - Files: `autoload/audio_manager.gd`
  - Test: The wind bed is always on. The madal layer fades in as Proof rises above 30 and 60.
- [ ] **T42 Paper look** · CHEAP
  - Files: `shaders/paper_grain.gdshader`, `scenes/fx/paper_grain.tscn`, `scenes/fx/horizon_parallax.tscn`, `scenes/game/game.tscn`
  - Test: 7% grain over everything. A mountain horizon parallaxes at the north edge. Props cast soft Night Blue drop shadows.
- [ ] **T43 Lights and snow** · CHEAP
  - Files: `scenes/fx/snow_particles.tscn`, `scenes/game/game.tscn`, `scenes/world/village.gd`
  - Test: Two snow layers. Glow on lights. Tea houses get brighter at dusk.
- [ ] **T44 Juice pass** · CHEAP
  - Files: `scenes/ui/hud.gd`, `scenes/visitors/visitor.gd`, `scenes/world/village.gd`, `scenes/world/clue.gd`
  - Test: Caught photo → flash and shake. Meters punch-scale on change. Villages pulse on rumor. Clues poof on plant and expire.
- [ ] **T45 Tutorial Day 1** · CHEAP
  - Files: `scenes/game/tutorial.gd`, `scenes/game/game.tscn`, `localization/strings.csv`
  - Test: Fresh run → the 4 GD §10 prompts advance on the right EventBus events. No loss is possible before step 4.
- [ ] **T46 MVP playtest and tune** · STRONG
  - Files: `content/balance/default_balance.tres`, `content/regions/langtang.tres`, `PLAN.md` (playtest log)
  - Test: 2 or 3 friends play. Score the GD §14 checklist. Fix the top 3 issues.

## M6 to M10: Target (one line each; expand into full tasks when you get there)
- [ ] **T47 Hunter** (follows tracks actively) · STRONG
  - Files: `content/visitors/hunter.tres`, `visitor.gd`
- [ ] **T48 Influencer** (constant filming: slow Proof while seeing the Yeti or a clue, high `rumor_power`, erratic wander) · STRONG
  - Files: `content/visitors/influencer.tres`, `visitor.gd`
- [ ] **T49 Region flow and intro screen** · STRONG
  - Files: `scenes/ui/region_intro.tscn`/`.gd`, `game_state.gd`, `day_controller.gd`
- [ ] **T50 Annapurna** · CHEAP ✋
  - Files: `scenes/regions/annapurna.tscn`, `content/regions/annapurna.tres`
  - Notes: ✋ layout; 4 to 5 villages with branching edges.
- [ ] **T51 Khumbu and weather** · STRONG ✋
  - Files: `scenes/regions/khumbu.tscn`, `content/regions/khumbu.tres`, `day_controller.gd`
  - Notes: snowstorm gives vision x0.6 and faster track fade; helicopter = a moving vision sweep.
- [ ] **T52 7-day run balance** · CHEAP
  - Files: `content/regions/*.tres`, `default_balance.tres`
- [ ] **T53 Stat perks** (Echo Howl, Cold Breath, Mountain Whisper, Quiet Roar) · CHEAP
  - Files: 4 `.tres` files plus stat hooks
- [ ] **T54 Behavior perks** (Snow Cloak, Fur Shedding, Misty Breath) · STRONG
  - Files: 3 `.tres` files, `yeti.gd`, `visitor.gd`
- [ ] **T55 Settings and save** (volumes, language, cone opacity) · CHEAP
  - Files: `scenes/ui/settings.tscn`/`.gd`, `game_state.gd`
- [ ] **T56 Key remapping** · CHEAP
  - Files: `settings.gd`, `input_setup.gd`
- [ ] **T57 Nepali** · CHEAP ✋
  - Files: `localization/strings.csv` (ne column)
  - Notes: ✋ native speaker review.
- [ ] **T58 Touch controls** (stick, Action/Clue/Spook buttons, auto-sneak on a light push) · STRONG
  - Files: `scenes/ui/touch_controls.tscn`/`.gd`, `hud.tscn`
- [ ] **T59 Android export** · CHEAP ✋
  - Files: `export_presets.cfg`
  - Notes: ✋ SDK setup and test on a device.
- [ ] **T60 Web performance pass** · STRONG
  - Notes: profile; fall back to CPUParticles and fewer lights.

## M11 to M12: Stretch
- [ ] **T61 Mustang** (open terrain, hunter-heavy) · CHEAP ✋
- [ ] **T62 Drone crew boss** · STRONG
  - Notes: thermal sweep that ignores cover; `shaders/thermal.gdshader`.
- [ ] **T63 Final region** · CHEAP ✋
- [ ] **T64 Meta unlocks** · CHEAP
  - Notes: `unlocked_ids` saved; gates perks and regions.
- [ ] **T65 Daily challenge seed** · CHEAP
  - Notes: seeds perk offers and wave jitter.

---

## Art and audio track (you, in parallel)

**Every image prompt:** `[STYLE BLOCK from AS §9]` + ", top-down three-quarter view, seen from slightly above" (A3) + the subject below.

**Image rules**
- PNG with transparency.
- Canvas = **2x** the in-game size (A10).
- Drop files at the exact path shown. The game picks them up automatically; until then it draws placeholder shapes.

**Audio rules**
- Formats: `.ogg` for music, `.wav` for short SFX.
- Loops must be seamless.
- Music and the madal layer: same BPM (ASSUMPTION: 90 BPM).

### For M1 (needed by T05 to T11)
| File | Canvas | Subject |
|---|---|---|
| `assets/art/characters/char_yeti_idle.png` | 192x192 | friendly shaggy white yeti standing, rounded silhouette, small dark eyes, thin dark outline |
| `char_yeti_walk_01.png`, `char_yeti_walk_02.png` | 192x192 | same yeti, mid-stride, left and right foot forward |
| `char_yeti_sneak.png` | 192x192 | same yeti crouched low, tiptoeing |
| `assets/art/props/prop_rock_large_01.png` | 256x192 | large snow-capped boulder |
| `prop_rock_small_01.png` | 128x96 | small snowy rock |
| `prop_pine_01.png` | 128x192 | single snowy pine tree |
| `prop_snowbank_01.png` | 256x128 | soft snow drift mound |
| `assets/art/backgrounds/bg_ground_snow_tile.png` | 512x512 | seamless tileable snow ground seen from above, faint wind ripples |
| `assets/art/vfx/vfx_footprint_yeti.png` | 64x64 | single large blue-grey footprint stamp in snow |

Audio (`assets/audio/sfx/`, `assets/audio/amb/`): `sfx_step_sneak_01..03.wav`, `sfx_step_walk_01..03.wav`, `sfx_step_sprint_01..03.wav`, `sfx_brush_erase.wav`, `amb_wind_loop.ogg`.

### For M2
| File | Canvas | Subject |
|---|---|---|
| `assets/art/visitors/visitor_trekker_walk_01.png`, `visitor_trekker_walk_02.png` | 144x144 | trekker with an orange jacket and backpack walking, cute simple proportions, thin dark outline |
| `assets/art/ui/ui_icon_notice_question.png`, `ui_icon_notice_alert.png` | 48x48 | round badge with a question mark shape; round badge with an exclamation shape (a shape, not text) |
| `ui_icon_proof.png` | 64x64 | simple camera icon, red |
| `assets/art/vfx/vfx_spook_ring.png` | 256x256 | swirling snow-flurry ring |

Audio: `sfx_camera_beep.wav`, `sfx_camera_click.wav`, `sfx_roar.wav`, `sfx_visitor_gasp.wav` (non-verbal), `sfx_blurry_photo.wav` (comic).

### For M3
| File | Canvas | Subject |
|---|---|---|
| `assets/art/props/prop_teahouse_01.png` | 320x320 | small Himalayan tea house with warm glowing amber windows, prayer flags, snowy roof |
| `prop_prayerflags_01.png` | 256x64 | string of five-color prayer flags (decorative) |
| `assets/art/props/clue_fur.png`, `clue_footprint.png` | 96x96 | tuft of white fur on snow; one clear, large yeti footprint |
| `assets/art/vfx/vfx_howl_ring.png` | 128x128 | soft echoing sound-wave rings |
| `assets/art/ui/ui_icon_legend.png` | 64x64 | gold star or mountain emblem |
| `ui_icon_clue_fur.png`, `ui_icon_clue_footprint.png`, `ui_icon_clue_howl.png` | 64x64 | icon versions of the three clues |
| `ui_minimap_paper.png` | 512x288 | blank folded paper map texture, pale |

Audio: `sfx_clue_place.wav`, `sfx_howl_low.wav`, `sfx_village_chime.wav`.

### For M4
| File | Canvas | Subject |
|---|---|---|
| `visitor_photographer_walk_01.png`, `visitor_photographer_walk_02.png` | 144x144 | photographer with a teal jacket and a big camera |
| `visitor_scientist_walk_01.png`, `visitor_scientist_walk_02.png`, `visitor_scientist_inspect.png` | 144x144 | scientist in a white coat over winter gear with a magnifier; the inspect pose is crouching |
| `assets/art/ui/ui_perk_light_paws.png`, `ui_perk_long_lungs.png`, `ui_perk_snow_brush.png` | 128x128 | soft paw print; lungs as a frosty breath swirl; pine-branch brush |
| `ui_sun.png`, `ui_moon.png` | 64x64 | paper-cut sun; crescent moon |

Audio: `sfx_ui_click.wav`, `sfx_perk_pick.wav`, `sfx_day_win.wav`, `sfx_day_lose.wav`.

### For M5
| File | Canvas | Subject |
|---|---|---|
| `assets/art/backgrounds/bg_sky.png` | 2560x1440 | soft dusk sky, flat bands |
| `bg_far_mountains.png`, `bg_mid_mountains.png`, `bg_near_ridge.png` | 2560x600, 2560x520, 2560x400 | AS §9 mountain layer template, seamless left and right (far, mid, near) |
| `assets/art/ui/ui_title_yeti.png` | 1024x768 | yeti peeking from behind a snowy ridge at night, tea-house lights below (no text) |
| `assets/art/vfx/vfx_paper_grain.png` | 512x512 | tileable greyscale paper grain |
| `vfx_snowflake.png` | 32x32 | soft round snowflake |

Fonts (`assets/fonts/`, from Google Fonts): `Baloo2-Bold.ttf`, `Mukta-Regular.ttf`, `Mukta-SemiBold.ttf`.

Music (`assets/audio/music/`): `mus_menu_theme.ogg` (bansuri and sarangi, calm), `mus_day_melody_loop.ogg`, `mus_madal_tension_loop.ogg` (same length and BPM as the melody).

### Target and Stretch (prepare when that milestone starts)
- **M6:**
  - `visitor_hunter_walk_01/02.png` (dark green)
  - `visitor_influencer_walk_01/02.png` (pink, selfie stick)
  - `sfx_phone_record.wav`
- **M7:**
  - Annapurna: `prop_stone_wall_01.png`, `prop_bridge_01.png`
  - Khumbu: `prop_ice_boulder_01.png`, `prop_crevasse_01.png`, `vfx_helicopter_top.png` (256x256)
  - Mountain strip variants named `bg_far_mountains_<region>.png`
- **M8:** 7 perk icons `ui_perk_<id>.png` (128x128).
- **M10:**
  - `ui_touch_stick_base.png` (256), `ui_touch_stick_knob.png` (128)
  - `ui_btn_action.png`, `ui_btn_clue.png`, `ui_btn_spook.png` (160)
  - `icon_512.png`, plus Android adaptive icons `icon_fg.png` and `icon_bg.png` (432x432)
- **M11:**
  - `visitor_drone_top.png` (192x192), `visitor_film_crew_walk_01/02.png`
  - Mustang props: `prop_red_cliff_01.png`, `prop_chorten_ruin_01.png` (respectful, no figures)
