class_name TrollIntroState
extends FighterState
## Forest Troll intro_drop: canopy leap -> heavy squash + ground_crack + 12px shake + troll_intro_01.

var _elapsed: float = 0.0
var _landed_impact: bool = false

const INTRO_DUR_SEC: float = 8.0 / 12.0


func enter(_payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	_landed_impact = false
	fighter.invuln_timer = INTRO_DUR_SEC + 0.22
	fighter.z_height = 240.0
	fighter.z_velocity = 0.0
	fighter.play_anim("intro_drop", true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _landed_impact and fighter.is_grounded():
		_landed_impact = true
		fighter.trigger_squash(Vector2(1.24, 0.78))
		fighter._anim_spawn_ground_crack()
		AudioManager.play_sfx("boss_roar")
		CombatEventBus.screen_shake_requested.emit(12.0, 0.28)
		var boss: ForestTrollBoss = fighter as ForestTrollBoss
		boss.play_intro_callout()
	if _elapsed >= INTRO_DUR_SEC + 0.2:
		state_machine.transition_to("idle")
