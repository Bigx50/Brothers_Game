extends Node
## Global typed event bus decoupling combat actors, stage directors, and HUD overlays.

signal player_hud_updated(character_id: String, hp: int, max_hp: int, meter: float, max_meter: float, pipe_uses: int, mood: String)
signal combo_updated(combo_count: int)
signal callout_requested(speaker_id: String, line_id: String, mood: String, is_banner: bool)
signal special_cutin_requested(character_id: String, line_id: String)
signal wave_banner_requested(line_id: String)
signal go_arrow_toggled(visible_state: bool)
signal boss_hud_updated(visible_state: bool, name_line_id: String, hp: int, max_hp: int)
signal stage_cleared(summary: Dictionary)
signal player_defeated()
signal enemy_defeated(xp_reward: int, score_reward: int)
signal screen_shake_requested(intensity_px: float, duration_sec: float)
signal banner_text_requested(display_text: String, tint_color: Color)
signal level_up_fx_requested(character_id: String, new_level: int, unlocked_moves: Array)
