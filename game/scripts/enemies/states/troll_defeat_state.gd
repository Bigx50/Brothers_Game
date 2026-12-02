class_name TrollDefeatState
extends FighterState
## Forest Troll comedic flat back collapse triggering long_troll_01 and clean despawn.

const COLLAPSE_SEC: float = 10.0 / 12.0

var _elapsed: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	fighter.hitbox.deactivate()
	fighter.set_telegraph(0.0)
	fighter.velocity = Vector2.ZERO
	fighter.play_anim("defeat_collapse", true)
	CombatEventBus.screen_shake_requested.emit(10.0, 0.28)
	CombatEventBus.callout_requested.emit("long", "long_troll_01", "laugh", true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= COLLAPSE_SEC + 1.1:
		fighter.queue_free()
