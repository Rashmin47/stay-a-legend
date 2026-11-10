# ART_STYLE.md: Stay a Legend

Single source of truth for visuals. Every asset, shader and UI element must follow this file.
Agents: do not invent new colors. Use the palette below only.

## 1. Look in one sentence

A **layered paper-cut Himalaya**: flat shapes, soft drop shadows between layers, subtle paper grain, glowing warm tea-house lights against cold blue snow.

## 2. Palette (hex, use only these)

| Name            | Hex       | Use                                    |
| --------------- | --------- | -------------------------------------- |
| Snow White      | `#F4F8FB` | Snow, highlights, UI text              |
| Glacier Blue    | `#BFD8E8` | Light snow shadows, ice                |
| Ice Shadow      | `#7FA6C4` | Mid-distance mountains, snow shade     |
| Mountain Indigo | `#3A4E6E` | Far mountains, rocks                   |
| Night Blue      | `#1B2A41` | Background, deep shadow, UI panels     |
| Teahouse Amber  | `#FFB347` | Warm light, villages, camera flash     |
| Prayer-flag Red | `#D64545` | Danger, Proof meter, flags             |
| Mountain Gold   | `#E8B84A` | Legend meter, rewards, perks           |
| Pine Green      | `#3F6B5A` | Trees only, sparingly                  |
| Yeti Fur        | `#E6E9EC` | Yeti body                              |
| Outline Ink     | `#2B2F3A` | Thin outlines (Yeti and visitors only) |

Prayer flags may use the five traditional flag colors (blue, white, red, green, yellow) as small accents only. Keep them decorative.

**Color rules**

- Max 5 to 6 colors visible in any one scene.
- Cold colors for the world, warm colors only for things that matter (villages, clues, light).
- Proof = red, Legend = gold. Never swap them.

## 3. Shapes and layers

- **Flat vector shapes**, no gradients inside shapes. Depth comes from layers and shadows.
- **Gameplay view:** classic 3/4 top-down. Ground is flat paper-cut patches. Characters and props (rocks, pines, houses) are drawn upright in a slight 3/4 view from above.
- **Parallax mountain layers (back to front)** are used for menus, region intro, day summary and as a far backdrop at the map edge: sky, far mountains, mid mountains, near ridge, foreground snow and flags. They are not the gameplay plane.
- Each layer has a soft shadow cast onto the layer behind it (offset about 6 to 10 px down, blur, 25% Night Blue).
- Edges slightly irregular, like hand-cut paper. No perfect geometric curves on mountains.
- Add a **paper grain overlay** (very low opacity, about 6 to 8%) over the whole scene.

## 4. Characters

- **Yeti:** big rounded silhouette, shaggy edge shapes, small dark eyes, no mouth detail. Must read clearly at about 96 px tall. Thin Outline Ink line.
- **Visitors:** simple, slightly cute proportions. One strong color accent each so they can be told apart at a glance (Trekker orange, Photographer teal, Scientist white coat, Hunter dark green, Influencer pink).
- Vision cones are drawn as soft translucent wedges (Amber for normal, Red when alert).
- Footprints: soft blue-grey stamps that fade over time.

## 5. Technical specs

- Base resolution **1280x720**, stretch mode `canvas_items`, aspect `keep`.
- Yeti about 96 px tall, visitors about 72 px, villages about 160 px wide.
- All sprites as **PNG with transparency**, or SVG for simple shapes.
- Texture filter: Linear (smooth paper look), not Nearest.
- Naming: `category_name_variant.png`, for example `visitor_trekker_walk_01.png`, `bg_far_mountains.png`.
- Folders: `assets/art/{characters,visitors,props,backgrounds,ui,vfx}`.

## 6. Lighting and effects (Godot)

- `WorldEnvironment` with glow ON (low intensity, warm bloom on bright areas).
- `PointLight2D` Amber for tea houses and camera flashes. Keep the scene darker than the lights so they pop.
- `GPUParticles2D` snow: two layers (far small slow, near large fast), Snow White at low opacity.
- Screen shake only on big events (avalanche, camera flash catch).
- Fog layer with a soft Glacier Blue gradient between parallax layers.

## 7. UI style

- Panels: Night Blue at 85% opacity, rounded corners (12 px), thin Mountain Gold border.
- Text: Snow White. Headings may use gold.
- Proof bar = Red fill. Legend bar = Gold fill. Stamina = Glacier Blue.
- Mini-map: paper-map look, villages as small amber dots, rumor flow as thin gold lines that pulse.
- Fonts: one rounded readable display font for headings, one clean sans for body. Must support Devanagari for Nepali text.

## 8. Audio direction

- Calm and tense, never loud. Bansuri flute and sarangi for melody, soft madal rhythm that rises with Proof, wind bed always present.
- Feedback sounds: soft snow crunch (sneak), heavy crunch (sprint), brush sweep (erase), low howl (clue), camera click (danger).

## 9. Image generation prompts

The full, improved prompt pack and workflow now lives in `ART_PROMPTS.md`. Prefer that file. The older templates below are kept only as a rough reference (ignore any "side view" wording; the game uses 3/4 view).
Always start with this **STYLE BLOCK**, then add the subject:

> STYLE BLOCK: layered paper-cut illustration, flat vector shapes, soft drop shadows between layers, subtle paper grain, limited palette of icy blues and whites with warm amber accents, Himalayan mountain theme, clean edges, no text, no watermark, game asset, plain flat solid background for easy cutout.

Templates:

- **Mountain layer:** "[STYLE BLOCK] A wide horizontal strip of jagged snowy mountain peaks, far distance, pale blue and indigo, transparent-friendly flat background, seamless left and right edges."
- **Yeti sprite:** "[STYLE BLOCK] Side view of a friendly shaggy white yeti walking, rounded silhouette, small dark eyes, thin dark outline, single character centered."
- **Visitor sprite:** "[STYLE BLOCK] Side view of a trekker with an orange jacket and backpack walking, cute simple proportions, thin dark outline, single character centered."
- **Tea house:** "[STYLE BLOCK] A small Himalayan tea house with warm glowing amber windows, strings of prayer flags, snowy roof, centered, game prop."
- **Clue props:** "[STYLE BLOCK] A set of small items on a plain background: blurry footprint in snow, tuft of white fur, broken branch, each separate with space between."

Consistency tips: generate all characters in one session, reuse the exact STYLE BLOCK, and fix one thing per regeneration.

## 10. Never do

- No realistic or photographic textures.
- No new colors outside the palette.
- No real deities or sacred figures in the art. Flags and mountains are fine, used respectfully.
- No visible text baked into images (text is rendered in Godot for localization).
- No more than 6 colors in a scene.
