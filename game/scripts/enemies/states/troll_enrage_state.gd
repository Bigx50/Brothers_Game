class_name TrollEnrageState
extends FighterState
## Forest Troll 50% HP enrage beat-chest state emitting troll_hurt_01 and boosting cadence +15%.

const ENRAGE_DUR_SEC: float = 7.0 / 12.0

var _elapsed: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	fighter.invuln_timer = ENRAGE_DUR_SEC
	fighter.velocity = Vector2.ZERO
	fighter.play_anim("enrage_half_hp", true)
	AudioManager.play_sfx("boss_roar")
	CombatEventBus.screen_shake_requested.emit(8.0, 0.24)
	CombatEventBus.callout_requested.emit("troll", "troll_hurt_01", "hurt", false)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= ENRAGE_DUR_SEC:
		state_machine.transition_to("idle")
