# AGENTS.md — BROTHERS (Godot 4.7 Beat-'Em-Up)

## Project Overview
- **Title:** BROTHERS (inspired by *Streets of Rage 2* and *Castle Crashers*).
- **Engine:** Godot 4.7 (`GL Compatibility` 2D renderer), GDScript with strict typing enabled (`var x: int = 0`, `untyped_declaration=2`).
- **Resolution:** `1920x1080` base viewport (`window/stretch/mode = "canvas_items"`, `window/stretch/aspect = "expand"`).
- **Playable Characters:** `long` (gold, fast), `pachai` (green, balanced), `anong` (blue, long reach), `phouma` (red, heavy grappler). Reference visual sheets live in `docs/art_refs/{Anong,Long,PaChai,Phouma}.png`.
- **Campaign:** 5 Levels, each with a unique Boss; Level 1 is **Bamboo Hollow** (Forest Troll Boss); Level 5 Final Boss is the **Evil Hmong Shaman Lord** (2 phases).

## Architectural Rules
1. **2.5D Depth System:** All fighters are `CharacterBody2D` nodes moving on `(x, y)` inside `YSortEntities` (`y_sort_enabled = true`). Vertical jumping/juggling uses `z_height: float` offsetting `VisualPivot.position.y = -z_height` while keeping `GroundShadow` locked at local `(0, 0)`.
2. **Depth-Aware Combat:** `Hitbox` and `Hurtbox` collisions MUST verify `absf(attacker.global_position.y - defender.global_position.y) <= lane_tolerance` (default `28.0` px) AND overlapping `z_height` ranges before applying damage. Keep `Hitbox` and `Hurtbox` vertical local Y offsets aligned at torso height (`y = -96`) so live 2D `Area2D` physics overlap always aligns with 2.5D depth math.
3. **Enemy AI Token System:** `AttackTokenManager` caps regular attackers at `2` simultaneous active attackers per player while others circle/flank.
4. **Data-Driven Progression:** Base stats, Lv 1–20 XP curve, STR/DEF/SPI/AGI stat points, and Lv 5 second special unlocks live in `.tres` `Resource` files under `game/data/` and persist via `ProgressionManager`.
5. **Single Source of Truth for Text:** Never hardcode player-facing dialogue or UI strings in GDScript. Use `tr("line_id")` referencing `game/text/lines.csv`, generated from `docs/script.md` via `python3 tools/generate_lines_csv.py`.
6. **Tone & Cultural Respect:** Keep brother banter Saturday-morning cartoon, warm, funny, and proud. Play Hmong highland heritage (*paj ntaub*, *kawm* baskets, timber homes) and folklore (*Poj Ntxoog*, *dab tuag*, spirit bridge) straight and respectfully—never mocking. **Do NOT add `dab tsog` anywhere unless explicitly approved by the user.**
7. **Animation Manifest Contract:** All Level 1 actors (`long`, `pachai`, `anong`, `phouma`, `bamboo_stalker`, `boar_bruiser`, `sling_imp`, `forest_troll`) follow `game/art/animation_manifest.json` (12 FPS stepped discrete tracks) and baked `.tres` `AnimationLibrary` resources. Combat states are the sole owner of `Hitbox.activate()`/`deactivate()` (disabling hitboxes on recovery/exit); baked clips MUST NOT key `Hitbox/CollisionShape2D:disabled`.

## Standard Verification Commands
```bash
python3 tools/generate_lines_csv.py --check
python3 tools/generate_level1_sprites.py --check
python3 tools/generate_level1_stage_art.py --check
godot --headless --path game --script res://tests/verify_level1_anims.gd
godot --headless --path game --script res://tests/run_tests.gd
```
