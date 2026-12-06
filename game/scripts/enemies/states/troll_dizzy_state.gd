class_name TrollDizzyState
extends FighterState
## Forest Troll 2.0s dizzy punish window with spinning comic stars after bull charge.

const DIZZY_SEC: float = 2.0

var _elapsed: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	var boss: ForestTrollBoss = fighter as ForestTrollBoss
	boss.is_dizzy = true
	boss.hitbox.deactivate()
	boss.set_telegraph(0.0)
	boss.velocity = Vector2.ZERO
	_elapsed = 0.0
	boss.play_anim("state_dizzy", true)
	AudioManager.play_sfx("troll_dizzy")


func exit() -> void:
	var boss: ForestTrollBoss = fighter as ForestTrollBoss
	boss.is_dizzy = false


func physics_update(delta: float) -> void:
	_elapsed += delta
	fighter.apply_ground_velocity(Vector2.ZERO)
	if _elapsed >= DIZZY_SEC:
		state_machine.transition_to("idle")
