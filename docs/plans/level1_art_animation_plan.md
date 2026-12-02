# BROTHERS — Level 1 Art Direction & Animation Implementation Plan (`level1_art_animation_plan.md`)

## 1. Header & Context (`AGENTS.md` / `.agents/` Ready)

- **Project:** BROTHERS (2.5D Beat-’Em-Up inspired by *Streets of Rage 2* and *Castle Crashers*)
- **Scope:** Level 1 (**Bamboo Hollow**) — Playable Character Models & Animations, Level 1 Minion Models & Animations, Forest Troll Boss Animations, and Traditional Hmong Southeast Asian Highland (Laos & Thailand) Stage Art.
- **Target Engine:** Godot 4.x (GDScript, strict typing, Forward+ or Compatibility 2D renderer).
- **Viewport & Scale:** `1920x1080` base resolution (`canvas_items` stretch, `expand` aspect). Standard character render height on screen: `220px–260px` (Phouma wider/stockier; Forest Troll Boss `~460px` tall).
- **Art Style Contract:** Bold Saturday-morning cartoon / arcade brawler aesthetic matching `docs/art_refs/` (`Anong.jpg`, `Long.jpg`, `PaChai.jpg`, `Phouma.jpg`):
  - Clean cel-shaded shapes with 2-tone shadows + crisp warm rim light.
  - Uniform dark charcoal-brown comic ink outlines (`#1E1918`, 3px at export scale — never pure `#000000` inside environments).
  - Stepped 12 FPS arcade animation cadence (snappy poses, clear anticipation, comic smear frames on fast strikes, zero floaty linear tweening on attacks).
- **Cultural & Tone Constraints:**
  - Setting draws authentically and respectfully from Hmong highland villages and mountain bamboo forests of Northern Laos (Luang Prabang / Xiangkhouang) and Northern Thailand (Chiang Mai / Doi Inthanon).
  - Warm, proud, vibrant daytime-to-golden-hour adventure mood; Hmong motifs (*paj ntaub* geometric borders, woven *kawm* bamboo baskets, timber highland homes) are treated with craft and pride—never parodied.
  - All dialogue/callouts come strictly from `game/text/lines.csv` generated from `docs/script.md`.
- **Zero Paid External Dependencies:** All shaders, parallax scrolling, hit-flashes, dust particles, and animation syncing run natively in Godot 4 with local PNG sprite sheets and GDScript.

---

## 2. Design & UX Tokens

### 2.1 Level 1 Color Palette — Highland Bamboo Hollow (Laos & Thailand)
Environment values stay in mid-saturation earthy and mossy registers so the four high-saturation brothers read instantaneously during 4-player combat.

| Token | Hex | Usage |
|---|---|---|
| `env_sky_zenith` | `#5B9BD5` | Upper highland sky wash |
| `env_mountain_mist` | `#8EB8B2` | Distant misty Laos/Thailand limestone karst ridges |
| `env_bamboo_far` | `#3F6A4E` | Mid-ground bamboo silhouettes (cool sage/teal bias so PaChai pops) |
| `env_bamboo_near` | `#5A7D43` | Foreground/playable-edge bamboo stalks & sunlit stalks |
| `env_soil_laterite` | `#B86F4B` | Walkable Southeast Asian red-ochre highland dirt trail |
| `env_soil_shadow` | `#7A432E` | Trail edge shadows, tree roots, ground depth shading |
| `env_timber_village` | `#6B4C35` | Traditional Hmong split-wood/timber highland structures & bridge |
| `env_sunbeam_gold` | `#FFE699` | Warm golden-hour canopy light shafts & dust motes (20% opacity) |
| `accent_paj_ntaub_red` | `#C93B3B` | Traditional geometric cloth trim on village banners & UI frames |
| `accent_paj_ntaub_teal` | `#2E8B84` | Secondary geometric embroidery accent on village shrines/gates |

### 2.2 Character Identity & Readability Tokens
To prevent **PaChai** (green) from blending into the bamboo backdrop, every playable character gets a `2.5px` dark ink outline shader (`character_outline.gdshader`), a subtle warm top-rim highlight, and a colored ground-ring indicator beneath their feet during co-op.

| Brother | Primary Hex | Secondary Hex | Visual Anchors (Must Preserve Across All Frames) | Silhouette & Weight Cue |
|---|---|---|---|---|
| **Long** | `#F5B700` (Gold) | `#1F242D` (Black) | Gold varsity jacket w/ black-outlined chest star, black cap, dark jeans, chunky gold sneakers | Lean forward rushdown stance; snappy hair/jacket-hem follow-through |
| **PaChai** | `#28B446` (Green) | `#F4F2EA` (White) | White retro helmet + orange/brown-rimmed goggles, green tank & fluttering neck scarf, black fingerless gloves, olive pants | Athletic centered stance; trailing green scarf acts as primary motion-arc cue |
| **Anong** | `#1E64D8` (Blue) | `#2CA6A4` (Teal) | Open blue zip hoodie w/ white teeth, black tee, double gold chain w/ pendants, teal-brim black cap, gold hoop earrings, blue fingerless gloves | Relaxed wide guard; extra-long arm extension + chain bounce on hits |
| **Phouma** | `#D92B2B` (Red) | `#555C3B` (Camo) | Red striped open track jacket, dark charcoal hoodie ("armor belly"), camo bucket hat, thick black glasses, red wrapped fists, striped track pants | Wide grounded tank silhouette; glasses NEVER fall off even during knockdown |

### 2.3 Animation Timing & Arcade Feel Tokens (12 FPS Base)
- **Jab / Light Combo (Hits 1–3):** `1–2` frames anticipation → `2` frames active (with comic smear arc) → `2–3` frames recovery.
- **Combo Finisher (Hit 4) / Heavy Attack:** `3–4` frames anticipation → `2` frames active → `4–5` frames recovery + `60ms` hit-stop + `4px` micro screen shake.
- **Enemy Telegraphs (Minions & Boss):** All uninterruptible or heavy enemy attacks MUST flash a `0.25s–0.45s` silhouette highlight (`#FF4D4D` glint or red ground ring) before the active frame so players can dodge, jump, or interrupt cleanly like *Streets of Rage 2*.
- **Impact Feedback:** Every landed hit triggers a `0.08s` white flash shader (`hit_flash.gdshader`), directional comic starburst spark VFX (`#FFF4B8` / `#FF8C24`), and character squash-and-stretch (`scale` pulse `1.12, 0.88` recovering over `0.1s`).

---

## 3. Data Schemas & State Architecture

### 3.1 Fighter Scene Tree Contract (`brother_base.tscn`, `enemy_base.tscn`, `forest_troll_boss.tscn`)
Every animated fighter shares an identical visual rig structure so `AnimationPlayer` and combat scripts work uniformly across brothers, minions, and bosses:

```text
FighterRoot (CharacterBody2D)               # Moves on (X, Y) walkable plane; y_sort_enabled on Stage
├── GroundShadow (Sprite2D)                 # Stays locked at local (0, 0); scales down as z_height increases
├── PlayerRing (Sprite2D)                   # Subtle brother-color ring (players only)
├── VisualPivot (Node2D)                    # Offset vertically by -z_height; flips scale.x = -1 when facing left
│   ├── BodySprite (Sprite2D)               # Uses character_outline + hit_flash ShaderMaterial
│   ├── WeaponSocket (Node2D)               # Attaches Metal Pipe sprite/animation override when equipped
│   ├── HitboxPivot (Node2D)                # Contains Hitbox (Area2D + CollisionShape2D) keyed by AnimationPlayer
│   ├── Hurtbox (Area2D)                    # CollisionShape2D keyed to crouch/knockdown height
│   └── VfxSocket (Marker2D)                # Spawns dust, sparks, sweat drops, impact rings
├── AnimationPlayer (AnimationPlayer)       # Master timeline driving frames, Hitbox toggles, SFX & VFX callbacks
└── ExpressionController (Node)             # Swaps HUD portrait texture: neutral, grit, hurt, laugh
```

### 3.2 Stage 1 Scene Tree Contract (`stage_01_bamboo_hollow.tscn`)

```text
Stage01BambooHollow (Node2D)
├── ParallaxSky (Parallax2D, scroll_scale = 0.05)          # Highland sky + soft clouds
├── ParallaxKarstMountains (Parallax2D, scroll_scale = 0.15) # Misty Laos/Thailand mountain ridges
├── ParallaxHmongVillage (Parallax2D, scroll_scale = 0.35)   # Terraced green hills, distant timber stilt/plank Hmong homes, rising hearth smoke
├── ParallaxBambooMid (Parallax2D, scroll_scale = 0.60)      # Dense bamboo grove + sunbeams + swaying shader
├── GroundPlane (Node2D, scroll_scale = 1.0)
│   ├── TrailTiles (Node2D)                                # Red laterite highland path, mossy stones, wooden stream bridge, boss clearing
│   └── WalkableBounds (StaticBody2D)                      # CollisionPolygon2D confining Y-lane depth
├── YSortEntities (Node2D, y_sort_enabled = true)          # Brothers, Minions, Forest Troll, Breakable Kawm Baskets, Egg Rolls, Pipes
├── ForegroundBamboo (Parallax2D, scroll_scale = 1.25)     # Out-of-focus dark foreground fern/bamboo silhouettes framing bottom corners
└── AtmosphereOverlay (CanvasLayer)                        # Subtle warm sunbeam gradient + floating golden pollen/leaves GPUParticles2D
```

## 4. Phased Implementation Spec

### Phase 1: Art Pipeline, Shaders & Animation Contract
Establish the shared visual tooling and placeholder-to-final sprite pipeline so all characters, minions, and bosses animate cleanly inside Godot 4.

- [x] Create `game/art/animation_manifest.json` and `game/combat/anim_clip_spec.gd` defining required clips, frame dimensions, FPS, and hitbox frame windows for players, minions, and the Forest Troll boss.
- [x] Write `game/shaders/character_outline_flash.gdshader` combining a crisp 2.5px comic ink outline, an optional boss/enemy telegraph red rim pulse (`telegraph_amount`), and an impact white flash (`flash_amount`).
- [x] Write `game/shaders/bamboo_sway.gdshader` for subtle vertex wind-sway on Stage 1 bamboo stalks, ferns, and village cloth banners.
- [x] Crop and export the 4 HUD expression portrait sets (`neutral`, `grit`, `hurt`, `laugh`) directly from `docs/art_refs/{Anong,Long,PaChai,Phouma}.jpg` into `game/art/portraits/<brother>/` (256x256 transparent PNGs).
- [x] Build `game/vfx/hit_spark.tscn`, `game/vfx/dust_puff.tscn`, `game/vfx/ground_crack.tscn`, and `game/vfx/telegraph_ring.tscn` with bold comic-style shapes matching the cartoon line weight.

### Phase 2: Playable Brothers Sprite Sheets, Animations & Special Cut-In

- [x] Generate/import sprite sheets into `game/art/characters/{long,pachai,anong,phouma}/` following the `320x320` grid cell spec and hook up `AnimationPlayer` tracks (frame, Hitbox toggle, SFX call, dust VFX call) in `game/characters/brother_base.tscn` + per-brother animation libraries (`game/characters/anim_libs/<brother>_anims.tres`).
- [x] Animate **Long** (`long_anims.tres`): fast low-lean run cycle, rapid snap-jabs with yellow smear arcs, spinning roundhouse finisher, and Special 1 — **Golden Dragon Rush** (blazing gold forward dash-flurry with stylized golden dragon aura trail + cut-in banner `long_special_01`).
- [x] Animate **PaChai** (`pachai_anims.tres`): bouncy scarf follow-through on walk/jump, crisp straight punch → elbow → shoulder check → rising kick chain, and Special 1 — **Whirlwind Sweep** (360° green-wind spinning kick launching surrounding foes + cut-in banner `pachai_special_01`).
- [x] Animate **Anong** (`anong_anims.tres`): calm high-guard idle with chain sway, extended long-reach palm/jab frames (+25% horizontal hitbox reach), stylish two-handed Metal Pipe twirl-swing (`anong_taunt_02`), and Special 1 — **Blazing Fist** (step-in blue-and-amber flaming straight punch sending a shockwave forward + cut-in banner `anong_special_01`).
- [x] Animate **Phouma** (`phouma_anims.tres`): heavy stomping walk with micro dust puffs, weighty chest-bump/double-palm hits, big overhead Grab Throw, hilarious Knockdown/Getup where he taps his still-intact black glasses (`phouma_hurt_01`), and Special 1 — **Quake Slam** (leaping belly-and-fist ground pound spawning `ground_crack.tscn` + shockwave ring + cut-in banner `phouma_special_01`).
- [x] Build `game/ui/special_cutin.tscn` — comic diagonal speed-line banner displaying the brother's grit portrait, character color strip, and `tr()` special callout for `0.65s` with subtle *paj ntaub* geometric border accents.

### Phase 3: Stage 1 Environment — Hmong Highland Bamboo Hollow (4 Zones)
Construct the 4-zone side-scrolling mountain path transitioning from village outskirts into the haunted bamboo clearing.

- [x] Create modular parallax art layers in `game/art/stages/stage_01_bamboo/`:
  - `sky_highlands.png` & `karst_mountains_mist.png` (Northern Laos/Thailand misty blue-green peaks).
  - `village_terraces_bg.png` (tiered green highland ridges with traditional wooden Hmong houses, thatched/shingle roofs, and gentle chimney smoke).
  - `bamboo_grove_mid.png` & `bamboo_canopy_fg.png` (clustered golden-green bamboo culms with swaying foliage shader).
  - `laterite_trail_ground.png` (warm red-ochre highland dirt path with exposed tree roots, stepping stones, wild ferns, and a weathered timber footbridge in Zone 3).
- [x] Create respectful Southeast Asian highland props in `game/art/props/stage_01/`:
  - **Destructible Props:** Woven bamboo *kawm* back-baskets (`prop_kawm_basket.tscn`) and wooden mountain market crates (`prop_wood_crate.tscn`) with 2-frame wobble + splinter break animation that drop Egg Rolls (`item_egg_roll.tscn`) or Metal Pipes (`item_metal_pipe.tscn`).
  - **Background Landmarks:** Wooden Hmong village entrance gateposts with subtle red/teal *paj ntaub* pennant cloth (Zone 1), mossy stone spirit marker with incense/bamboo offerings (Zone 2), mountain creek footbridge (Zone 3), and circular sunlit bamboo-ring boss clearing (Zone 4).
- [x] Assemble `game/levels/stage_01_bamboo.tscn` wiring `Parallax2D` scroll scales, `YSortEntities`, `WalkableBounds`, golden sunbeam particles, and `WaveLock` camera zones (**Zone 1:** Village Trail, **Zone 2:** Bamboo Bend, **Zone 3:** Creek Bridge, **Zone 4:** Troll Clearing).

### Phase 4: Level 1 Minions — 3 Highland Silhouettes
Design 3 readable cartoon minion silhouettes native to the cursed Laos/Thailand bamboo highlands (saving undead *dab tuag* for Stage 3+ per campaign pacing).

- [x] **Build Minion 1 — Bamboo Stalker** (`game/enemies/bamboo_stalker.tscn`, `game/art/enemies/bamboo_stalker/`):
  - **Visual Design:** Wiry forest spirit-bandit wearing a woven conical bamboo hat, dark indigo highland tunic, wrapped shins, and carrying a split-bamboo staff; glowing amber eyes under the hat brim.
  - **Animations:** `idle` (4f), `walk` (6f), `attack_staff_poke` (5f, 2f wind-up glint), `hurt_light` (2f), `knockdown_air` (3f), `getup` (4f), `defeat_poof` (4f, dissolves into swirling bamboo leaves).
- [x] **Build Minion 2 — Cursed Mountain Boar-Bruiser** (`game/enemies/boar_bruiser.tscn`, `game/art/enemies/boar_bruiser/`):
  - **Visual Design:** Stocky purple-charcoal highland brute wearing a carved wooden wild-boar mask, moss-wrapped shoulders, and heavy rope belt; visibly wider than Bamboo Stalkers so players prioritize him.
  - **Animations:** `idle` (4f), `walk` (6f, heavy stomp), `attack_shoulder_charge` (7f: 3f foot-scrape telegraph w/ red flash → 2f lunge → 2f skid), `attack_haymaker` (6f), `hurt_light` (2f), `knockdown_air` (3f), `getup` (5f), `defeat_poof` (4f).
- [x] **Build Minion 3 — Highland Sling Imp** (`game/enemies/sling_imp.tscn`, `game/art/enemies/sling_imp/`):
  - **Visual Design:** Small mischievous mossy-green forest sprite with leafy ears, ragged brown loincloth, and a bamboo-sling/seed-pod pouch; crouches and hops around the back lanes.
  - **Animations:** `idle` (4f), `hop_move` (4f), `attack_sling_shot` (6f: spins sling visibly overhead as telegraph → fires glowing nut/stone projectile `proj_forest_stone.tscn`), `hurt_light` (2f), `knockdown_air` (3f), `defeat_poof` (4f).

### Phase 5: Level 1 Boss Fight Art & Animation — Forest Troll
Give Stage 1 a memorable *Streets of Rage 2* / *Castle Crashers* climax in the sunlit bamboo clearing.

- [x] **Design & export Forest Troll sprite sheets** (`game/art/bosses/forest_troll/`, `560x560` cells):
  - **Visual Design:** Towering (`~460px` on screen) hulking cartoon highland troll with mottled olive-slate stone/bark skin, wild tangled moss mane, twin protruding tusks, knotted bamboo-and-vine loincloth, and a massive uprooted gnarled bamboo-root club wrapped in vines. Distinct warm moss/stone palette so he contrasts sharply against both the red dirt floor and all 4 brothers.
- [x] **Build `game/enemies/bosses/forest_troll_boss.tscn` and `forest_troll_anims.tres` with complete combat choreography:**
  - `intro_drop` (8f): Leaps down from upper bamboo canopy, lands with heavy squash + `ground_crack.tscn` + `12px` camera shake + roaring pose triggering `troll_intro_01` ("FOUR SNACKS. ONE TROLL.") and Boss HP bar slide-in.
  - `idle` (4f) & `walk_stomp` (6f): Heavy rhythmic shoulder sway; footfalls trigger subtle dust puffs.
  - `attack_club_slam` (9f): Raises giant club high overhead (4f anticipation + `telegraph_ring.tscn` expanding on target ground lane) → 2f violent downward smash (spawns `ground_crack.tscn` + radial dust wave) → 3f club stuck briefly in dirt (clear punish window).
  - `attack_club_sweep` (7f): Wide horizontal forearm/club swing clearing players crowding his front (3f pull-back telegraph → 2f wide smear arc → 2f recovery).
  - `attack_bull_charge` (10f): Snorts steam from nostrils (4f foot-scrape telegraph) → 4f barreling rush across the clearing → 2f wall-bonk stagger into `state_dizzy`.
  - `state_dizzy` (4f loop): Sways with spinning comic stars above head for `2.0s` after a missed charge (high-reward combo/grab window).
  - `enrage_half_hp` (7f): Triggers once at `<= 50%` HP — beats chest, eyes glow hot amber, shakes off loose moss/leaves, triggers `troll_hurt_01` ("Snacks... hit back?!"), speeds up attack cadence by 15%.
  - `hurt_armor` (2f) & `hurt_stagger` (3f): Subtle flinch on light hits during super-armor; full recoil on finishers/specials.
  - `defeat_collapse` (10f): Drops club, wobbles backwards, falls flat onto back with comedic tongue-out / X-eyes swirl, triggering `long_troll_01` ("Bamboo's clear. Shaman's next.") and Stage Clear flow.

## 5. Verification Plan & Deterministic Checks

Run these deterministic checks after completing each phase before marking the plan complete:

1. **Animation Manifest Audit (Headless Godot Script `tests/verify_level1_anims.gd`):**
   - Run `godot --headless --path game --script res://tests/verify_level1_anims.gd`.
   - Assert every required clip in `game/art/animation_manifest.json` exists in `AnimationPlayer` for **Long**, **PaChai**, **Anong**, **Phouma**, all 3 Level 1 minions (**Bamboo Stalker**, **Boar-Bruiser**, **Highland Sling Imp**), and **ForestTrollBoss**.
   - Assert every attack clip explicitly enables `Hitbox/CollisionShape2D.disabled = false` ONLY on its declared `hitbox_frames` and ALWAYS resets `disabled = true` on the final frame (prevents stuck active hitboxes).
2. **Silhouette & Readability Check (`Stage01BambooHollow` Playtest):**
   - Spawn all 4 brothers simultaneously on `stage_01_bamboo.tscn` in Zones 1, 2, 3, and 4.
   - Verify **PaChai** (green) maintains clear edge separation from mid-ground and foreground bamboo via the `2.5px` outline + cool-sage background value contrast.
   - Verify **Phouma**'s glasses remain visibly on his face across `idle`, `hurt_light`, `knockdown_ground`, and `getup`.
3. **2.5D Depth & Y-Sort Verification:**
   - Walk a brother behind and in front of `prop_kawm_basket.tscn`, `BambooStalker`, and `ForestTrollBoss`; verify clean Y-sort draw order switching based on ground-shadow Y coordinate while jumping (`z_height > 0`) never shifts the shadow away from `(X, Y)`.
4. **Boss Fight Choreography & Script Integration Check:**
   - Enter Zone 4 (Troll Clearing), confirm `intro_drop` fires `tr("troll_intro_01")`, confirm `telegraph_ring.tscn` appears at least `0.30s` before `attack_club_slam` hitbox activates, confirm `enrage_half_hp` fires `tr("troll_hurt_01")` at 50% HP, and confirm `defeat_collapse` fires `tr("long_troll_01")` with zero missing `tr()` keys in Godot's output log.
5. **Performance Budget Check:**
   - With 4 brothers + 6 minions + active sunbeam/dust particles on screen at `1920x1080`, verify frame time stays under `16.6ms` (60 FPS locked) with zero texture-swap stutters.
