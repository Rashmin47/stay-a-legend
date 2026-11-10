# GAME_DESIGN.md: Stay a Legend

Sections are numbered so agents can read only what they need.

## 1. Pitch and pillars
**Pitch:** You are the Yeti. Visitors keep coming to your mountain with cameras. Don't fight them. Make sure nobody ever **proves** you exist, while keeping the **legend** alive.

**Pillars**
1. **Mystery, never fact:** the fun is balancing between hidden and legendary.
2. **Readable tension:** the player always understands why they are in danger.
3. **Funny and warm:** playful tone, never gory or violent. Nobody is hurt.
4. **One more day:** short days, clear goals, meaningful perk choices.
5. **Nepal flavor:** Himalayan regions, tea houses, prayer flags, folk music, Nepali language option.

**Engine/Platform:** Godot 4.x, 2D top-down, GDScript. Desktop first, then Android and Web.

## 2. Core rules
Two meters:
| Meter | Range | Meaning | Rule |
|---|---|---|---|
| **Proof** | 0 to 100 | Hard evidence you exist | 100 = lose the run |
| **Legend** | 0 to 100 | Strength of belief in stories | Must reach the day's target |

- Proof **decays slowly** while nobody sees you (about 1 per 10 s), so a bad moment is recoverable.
- Legend **decays slowly** if no clues exist (about 1 per 8 s), so hiding forever doesn't work.
- Win a day: Legend >= day target when the day timer ends, with Proof < 100.
- Lose a run: Proof reaches 100.

## 3. Day structure
- A day lasts **5 to 7 minutes** (timer shown as a sun moving across the sky, which also changes the lighting).
- Visitors spawn in scheduled waves from trail entrances.
- Time-of-day effects: dusk makes visitors' vision shorter but lights brighter. Night makes clues more believable but drones more dangerous (final region).
- End of day: summary screen, then pick 1 of 3 perks, then next day.

## 4. Player actions
| Action | Key idea | Effect | Cost/risk |
|---|---|---|---|
| Move | WASD / stick | Normal speed | Leaves light tracks |
| Sneak | Hold Shift | Slow, quiet, faint tracks | Slow |
| Sprint | Hold Space | Fast, deep tracks, noise | Uses Stamina |
| Hide | Stand in cover | Breaks line of sight, regenerates stamina | Limited cover |
| Erase tracks | E near footprints | Brushes tracks away | Takes about 1.5 s, you are exposed |
| Plant clue | Q | Places a chosen clue (fur, footprint, howl) | Costs Stamina, has a cooldown |
| Spook | R | Roar or snow flurry that redirects visitors | Costs Stamina, makes noise |

Mobile: virtual stick plus 3 large buttons (Action, Clue, Spook), with auto-sneak when the stick is lightly pushed.

## 5. Clues
Each clue is a `ClueData` Resource with: `blur` (0 to 1), `believability`, `proof_risk`, `legend_gain`, `lifetime`.
- **Blurrier clue** = low Proof risk, lower Legend gain.
- **Clearer clue** = higher Legend gain but higher Proof risk.
- Scientists inspecting a clue up close add Proof based on its clarity.
- **Overplanting penalty:** more than 3 active clues in a region gives diminishing Legend returns (looks fake).
- Clues fade over their lifetime.

## 6. Visitors
Each is a `VisitorData` Resource: `speed`, `vision_range`, `vision_angle`, `curiosity`, `rumor_power`, `proof_power`, `skepticism`.

| Visitor | Behavior | Main effect |
|---|---|---|
| Trekker | Walks trail, startles easily, tells stories at tea house | Spreads Legend |
| Photographer | Wanders off-trail for shots, long-range camera cone | Medium Proof |
| Scientist | Inspects clues closely, debunks stories | Raises Proof, lowers belief |
| Hunter | Follows footprints actively | Forces track erasing |
| Influencer | Films constantly, loud, unpredictable | Fast Proof AND big rumor spread |
| Drone crew (boss) | Thermal drone sweeps, ignores snow cover | Final-day challenge |

**States (AI):** Walk Trail, Investigate (noticed something), Alarmed, Photograph, Leave. Detection is gradual: a vision cone fills a "notice" bar before anything is registered, so players get a chance to react.

## 7. Rumor network
- Villages (tea houses) are nodes in a graph. Each has `belief` 0 to 100.
- A visitor who noticed a clue becomes a **carrier**. On arriving at a village, they add belief proportional to clue believability and their `rumor_power`.
- Belief spreads along graph edges slowly and decays slowly.
- Scientists lower belief on villages they reach.
- **Legend = weighted average of village belief.**
- Mini-map shows nodes, belief level, and rumor flow lines.

## 8. Progression
**Perks (`PerkData`, pick 1 of 3 each day):**
Snow Cloak, Echo Howl, Light Paws, Fur Shedding, Cold Breath, Mountain Whisper, Long Lungs (stamina), Quiet Roar, Snow Brush (faster erase), Misty Breath.

**Regions (one per chapter, 7 days per run):**
1. Langtang: tutorial valley, trekkers only
2. Annapurna: busy trails, photographers
3. Khumbu: scientists, helicopters, weather
4. Mustang: open terrain, little cover, hunters
5. Final: documentary crew with thermal drone

Between runs (meta): unlock new perks and regions (kept simple: a stored list of unlocked IDs).

## 9. Difficulty and balance (starting numbers, tune later)
| Item | Start value |
|---|---|
| Day length | 360 s |
| Stamina | 100, sprint -20/s, regen +15/s when still |
| Erase time | 1.5 s per footprint cluster |
| Trekker vision | 220 px, 70 degrees |
| Photographer vision | 420 px, 40 degrees |
| Notice time (full cone exposure) | 1.2 s |
| Proof gain per clear sighting | +25 |
| Legend target | Day 1: 30, rising 8 per day |
Keep all of these in Resources or `@export` variables.

## 10. Tutorial
Day 1 in Langtang: one Trekker at a time, with prompts: "Sneak behind the rock", "Erase the tracks", "Plant a clue", "Watch the village glow". No fail state until step 4.

## 11. Screens and UI
Main menu, Region/day intro, HUD (Proof bar, Legend bar, stamina, timer, mini-map), Pause, Perk select, Day summary, Game over, Settings (volume, language English/Nepali, accessibility).
Accessibility: colorblind-safe shapes on meters (icons, not only color), adjustable vision-cone opacity, remappable keys.

## 12. Scope
**MVP (must ship):** Yeti, 3 visitor types, 1 region, clues, rumor graph, Proof/Legend, 3 perks, day loop, HUD, basic audio, juice.
**Target:** all 5 visitor types, 3 regions, 10 perks, Nepali localization, Android export.
**Stretch:** boss drone, remaining regions, meta unlocks, daily challenge seed.

## 13. Risks
| Risk | Mitigation |
|---|---|
| Rumor system too complex | Start with 3 villages and linear spread, then add graph edges |
| Stealth feels unfair | Gradual notice bar, visible cones, generous recovery |
| AI breaks Godot syntax | `CLAUDE.md` rules plus headless check after every task |
| Art inconsistency | `ART_STYLE.md` palette and shared prompt STYLE BLOCK |
| Scope creep | MVP list above is the only priority until it is fun |

## 14. Success checklist
- [ ] Hiding and erasing tracks feels tense and satisfying
- [ ] A new player explains "Proof vs Legend" after one day
- [ ] A bad clue can backfire in a funny way
- [ ] The mini-map clearly shows rumors spreading
- [ ] Every run ends with a "one more day" feeling
