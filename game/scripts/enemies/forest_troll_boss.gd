class_name ForestTrollBoss
extends EnemyFighter
## Stage 1 Bamboo Hollow mini-boss with 50% HP rage transition and script.md callouts.

var enraged: bool = false
var _intro_played: bool = false
var _use_charge_next: bool = false


func _ready() -> void:
	if archetype == null:
		archetype = load("res://data/enemies/forest_troll.tres") as EnemyArchetypeResource
	super._ready()
	add_to_group("bosses")
	_emit_boss_hud(true)


func play_intro_callout() -> void:
	if _intro_played:
		return
	_intro_played = true
	CombatEventBus.callout_requested.emit("troll", "troll_intro_01", "grit", true)


func choose_next_attack() -> AttackData:
	if archetype == null:
		return null
	if enraged and archetype.secondary_attack != null:
		_use_charge_next = not _use_charge_next
		return archetype.secondary_attack if _use_charge_next else archetype.primary_attack
	return archetype.primary_attack


func _on_hit_received(attacker: FighterBase, attack: AttackData, final_damage: int) -> void:
	if not enraged and current_hp > 0 and float(current_hp) <= float(max_hp) * 0.5:
		enraged = true
		move_speed = archetype.move_speed * 1.25
		CombatEventBus.callout_requested.emit("troll", "troll_hurt_01", "hurt", false)

	# Boss resists single-jab hitstun during attack windups unless launched/knocked down
	var super_armored: bool = (
		state_machine != null
		and state_machine.current_state_name == "attack"
		and not attack.is_special
		and not attack.causes_knockdown
		and current_hp > 0
	)
	if super_armored:
		_emit_boss_hud(true)
		return

	super._on_hit_received(attacker, attack, final_damage)
	_emit_boss_hud(current_hp > 0)


func _emit_boss_hud(visible_state: bool) -> void:
	var name_id: String = archetype.display_name_id if archetype != null else "ui_hud_boss_troll_01"
	CombatEventBus.boss_hud_updated.emit(visible_state, name_id, current_hp, max_hp)
