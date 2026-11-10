# ART_PROMPTS.md: Stay a Legend art generation guide

Goal: consistent, polished, game-ready art with no "AI slop". Read `ART_STYLE.md` first (palette, sizes). This file is how to actually produce the assets.

## 0. View (decided)
- Gameplay is **classic 3/4 top-down**: ground as flat paper-cut patches, characters and props drawn upright in a slight 3/4 view from above.
- Wide mountain panoramas are for menus, region intros, summary screens and the map backdrop only.

## 1. Why AI art looks like slop, and the fix
| Slop symptom | Cause | Fix |
|---|---|---|
| Glossy 3D / plastic look | Vague style words | Say "cut from matte card stock, flat color fills, no gradients, no gloss" |
| Different look every image | No fixed reference | Always attach the **anchor image** and **character sheet** |
| Too much tiny detail | Model fills space | Ask for "simplified bold shapes, readable at 96 px tall, 3 to 5 tonal steps" |
| Muddy, off-palette colors | Colors not named | Give color **names + hex**, then verify and fix in an editor |
| Weird anatomy, extra limbs | Complex poses | Simple poses, one subject per image, reject and retry |
| Random text and symbols | Model hallucination | "No text, no letters, no logos, no watermark" and crop/clean |
| Perfectly symmetric, generic | Default composition | Specify asymmetry, irregular hand-cut edges, a clear silhouette |
| Cluttered backgrounds | Not specified | "Plain flat solid #FF00FF background, no shadow on background" |

## 2. Workflow (do in this order)
1. **Mood board:** generate 6 to 8 scenes with the Master Style Block (section 3). Pick the ONE that best matches the vision. This is the **anchor image**. Save it as `assets/art/_refs/anchor.png`.
2. **Character sheets:** for the Yeti and each visitor, generate one clean reference pose using the anchor as an image reference. Pick the best, save in `_refs/`.
3. **Finals:** for every asset, attach the anchor + the relevant sheet, use the prompts in section 5, generate **4 variants**, pick the best.
4. **Fix manually** (section 8): cutout, palette check, cleanup. Fixing is faster than re-rolling forever.
5. **Import test:** put it in Godot at real size over a real ground tile. If it doesn't read at game size, simplify and redo.
6. **Log it:** add a line to `assets/SOURCES.md` (tool, date, prompt used, file).

Use one chat session per asset family (all visitors in one session, all props in another) so the model keeps the style in context.

## 3. Master Style Block v2 (paste at the start of every prompt)
```
Style: layered paper-cut illustration, as if cut from matte card stock and stacked. Flat color fills, no gradients, no gloss, no photorealism, no 3D render look. Bold simplified shapes with slightly irregular hand-cut edges. A thin pale paper edge visible on shapes. Soft contact shadows only where layers overlap. Only 3 to 5 tonal steps per object. Subtle paper grain. Cold icy world with rare warm amber accents.
Palette (use only these): Snow White #F4F8FB, Glacier Blue #BFD8E8, Ice Shadow #7FA6C4, Mountain Indigo #3A4E6E, Night Blue #1B2A41, Teahouse Amber #FFB347, Prayer-flag Red #D64545, Mountain Gold #E8B84A, Pine Green #3F6B5A, Yeti Fur #E6E9EC, Outline Ink #2B2F3A.
View: classic 3/4 top-down view, slightly from above.
Avoid: text, letters, logos, watermark, gradients, glow, neon, glossy shine, realistic textures, busy background, extra limbs, extra fingers, characters from existing games, films or brands.
```
Note: image models follow hex codes loosely. Always check colors afterwards (section 8).

## 4. Prompt anatomy
Write every prompt in this order, short and concrete:
1. **Subject and role** ("a friendly shaggy yeti, the player character")
2. **View and pose** ("3/4 front view, standing idle, slight lean")
3. **Shape language** ("big rounded silhouette, shaggy zig-zag fur edges, tiny dark eyes, no mouth")
4. **Format** ("single character, centered, full body, generous empty margin")
5. **Background** ("plain flat solid #FF00FF background, no shadows on it")
6. Then the **Master Style Block**.

One subject per image (except prop sheets). Specific nouns beat adjectives. Never use living artists' names or brand names.

## 5. Asset prompts (copy and adapt)

### 5.1 Anchor mood scene (step 1)
```
A small snowy Himalayan valley scene, classic 3/4 top-down view: flat snow ground patches, three rocks, two pine trees, a small tea house with glowing amber windows, a string of prayer flags, a faint trail of footprints. Calm and slightly mysterious, dusk lighting. Clear layered paper-cut depth. [Master Style Block]
```
Generate several. Pick one. Re-use as reference for everything.

### 5.2 Yeti (player)
Pose 1 (reference sheet):
```
The player character: a friendly shaggy white yeti, 3/4 front view, standing idle, big rounded silhouette, shaggy zig-zag fur edges, small dark eyes, no mouth, short thick arms, large feet. Single character, centered, full body, large empty margin. Plain flat solid #FF00FF background. [Master Style Block]
```
Follow-ups (attach the chosen pose as reference):
```
Same character as the reference, exactly the same style, proportions and colors. Pose: sneaking, crouched low, head down. Everything else identical.
```
Poses needed: idle, sneak, sprint lean, hiding (crouched small), roar, erasing (brushing with hand), planting clue. Start with **idle, sneak, roar** only (MVP).

### 5.3 Visitors (one session, all five)
Common line: "Same style and scale family as the reference yeti. Cute simplified proportions, big head, small body, 3/4 front view, standing idle, single character, centered."
- **Trekker:** orange jacket, big backpack, wool hat, walking pole
- **Photographer:** teal vest, large camera on neck, wide hat
- **Scientist:** white coat, round glasses, clipboard, small backpack
- **Hunter:** dark green coat, hood, rope on shoulder, no weapons visible
- **Influencer:** pink jacket, phone on a selfie stick, bright scarf
No weapons shown anywhere. Keep the tone playful.

### 5.4 Props (prop sheets, 4 to 6 items per image)
```
A prop sheet on a plain flat solid #FF00FF background: 3 different snow-covered rocks, 2 pine trees, 1 snow drift mound. Each object separate with wide empty space between them, same 3/4 view, upright, simplified bold shapes. [Master Style Block]
```
More sheets: tea house (2 variants), prayer-flag string poles, dead log and bare shrub, small cute yak (ambient animal), camp tent, frozen pond.

### 5.5 Clues and icons
```
An icon sheet on a plain flat solid #FF00FF background: a blurry large footprint in snow, a tuft of white fur, a broken branch, a curved sound-wave symbol for a distant howl. Each separate, simple, readable at 64 px. [Master Style Block]
```
UI icons (Proof eye, Legend star, stamina, perk icons): generate in sets of 6 with identical style, "simple flat icon, centered, thick shapes".

### 5.6 Ground tiles
```
A seamless tileable top-down snow ground texture, flat Snow White and Glacier Blue paper patches with very subtle paper grain and a few tiny Ice Shadow flecks, no objects, no strong shadows, soft and calm. [Master Style Block]
```
Variants: packed trail, thin ice, rocky ground. Check tiling in Godot (offset by half and look for seams).

### 5.7 Backdrop panoramas (menus, intros)
5 layers, each its own image, wide format (about 16:5), **same horizon height** so they stack:
```
A wide horizontal strip of [far / mid / near] snowy Himalayan mountain peaks, [Ice Shadow and pale blue / Mountain Indigo / dark Night Blue] tones, jagged irregular paper-cut ridgeline, empty flat solid #FF00FF background above the peaks, seamless left and right edges. [Master Style Block]
```
Key art (menu): the Yeti peeking from behind a rock at a distant camera trekker, under a big moon. Compose in Godot, do not bake the title text into the image.

### 5.8 Do not generate with AI
- Vision cones, glow, particles, snowflakes, soft circles, UI panels: do these in Godot (shaders, particles, `StyleBox`).
- Fonts and logo text: use fonts in Godot (Devanagari support needed for Nepali).
- Animation frame-by-frame: see section 9.

## 6. Consistency rules
- Always attach anchor + relevant character sheet.
- Say "Same character as the reference, change only: ..." when making variants.
- Keep proportions fixed: Yeti about 96 px tall, visitors about 72 px (see `ART_STYLE.md`). Generate larger (about 1024 px tall), scale down with `tools/cutout.py` (section 14).
- If a character drifts, restart the chat session from the reference and don't continue the drifting thread.

## 7. Transparency and cutout
- Many generators can't output true transparency. Use the flat **#FF00FF** background (not in our palette, easy to remove).
- Remove it with `tools/cutout.py` (section 14). Manual fallback in Krita, GIMP or Photopea: select by color, grow 1 px, delete, then **defringe** to remove pink edges.
- If the tool can output real transparent PNG, use that and still check the edges on a dark and a light background.
- Never bake drop shadows on the background. Contact shadows are added in Godot (a soft ellipse sprite under characters).

## 8. Quality gate (reject or fix if any fails)
- [ ] Silhouette is readable at game size (view at 100%, then squint)
- [ ] Only palette colors (use the eyedropper on 5 spots; shift hue if off)
- [ ] Flat fills, no gradients or noisy texture
- [ ] No text, symbols, or watermark artifacts
- [ ] Clean edges, no pink fringe, no stray pixels
- [ ] Anatomy sane (hands, feet, glasses, straps)
- [ ] Same lighting direction and style as the anchor
- [ ] Fits the size table and 3/4 view
- [ ] Looks good next to the other finished assets (put them in one test scene)

**Fix instead of re-rolling:** hue/saturation adjustment to snap colors, erase stray details, crop to tight bounds, fill small gaps, flatten shading by painting a flat color over gradient areas.

## 9. Animation strategy (cheap and consistent)
AI is poor at consistent animation frames. Don't generate walk cycles.
- Use **2 to 3 poses** per character (idle, sneak, roar) as separate images.
- Animate in Godot with `AnimationPlayer` and Tweens: bobbing, squash and stretch, lean, flip, quick swaps between poses. Paper-cut style tolerates this very well and looks intentional.
- Add footstep puffs and snow particles in Godot.

## 10. Export checklist
- PNG, transparent background, tight crop with 2 to 4 px padding
- Names: `category_name_variant.png` (for example `visitor_trekker_idle.png`)
- Folders: `assets/art/{characters,visitors,props,tiles,clues,backgrounds,ui}`
- In Godot: texture filter Linear, enable mipmaps for large sprites if downscaled a lot
- Test: place on a ground tile and view at 1280x720

## 11. Fix phrases for iteration
- "Keep everything identical, change only the hat color to Teahouse Amber."
- "Simplify: fewer shapes, bolder silhouette, remove small details."
- "Remove all gradients and shading, flat color fills only."
- "Make the edges more hand-cut and irregular, less perfectly smooth."
- "Same pose and style, but the character faces left."
- "Remove the outline glow and any text."

## 12. Practical and legal
- Check each generator's terms for **commercial use** before shipping.
- Some stores ask you to disclose AI-generated content. Check the rules of where you publish.
- Keep `assets/SOURCES.md` with tool, date, prompt and file for every generated asset.
- No real people, no existing characters or brands, no living artists' names in prompts.
- Prefer hand-fixing and combining AI output with your own shapes and Godot effects. A unique final look is also better quality.

## 13. Order to produce (matches MVP)
1. Anchor image
2. Yeti: idle, sneak, roar
3. Trekker, Photographer, Scientist
4. Ground tiles (snow, trail) and 1 prop sheet (rocks, pines, drift)
5. Tea house, clue icons, UI icons
6. Backdrop layers and menu key art
7. Remaining visitors (Hunter, Influencer), more props, extra poses

## 14. Into the project
1. Save the raw download to `../stay-a-legend-art_source/<folder>/category_name_variant.png`. Originals and rejects never go inside the project.
2. For **prop sheets**, crop each object into its own file first (any editor; leave the magenta around it).
3. Run the cutout, putting the reference pose first so all poses share its scale:
   ```
   tools/cutout.py --height 192 --out assets/art/characters ../stay-a-legend-art_source/characters/yeti_idle.png ../stay-a-legend-art_source/characters/yeti_sneak.png
   ```
   Heights (2x in-game): Yeti 192, visitors 144, others per the TASKS.md art track. Pink-heavy art (Influencer): add `--lo 100`.
4. Tiles and backgrounds are not cut out: `sips -Z 512 file.png` (tile) or `sips -Z 2560 file.png` (backdrop).
5. Open Godot once (it imports), then ask an agent to update `assets/ASSETS.md` (sizes only, no viewing) and `assets/SOURCES.md`.
6. Reference images go in `assets/art/_refs/`. It contains `.gdignore`, so Godot skips them.
7. Commit art separately from code ("art: yeti poses"), including the `.import` files.
