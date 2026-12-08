class_name AttackTokenManager
extends Node
## Central stage attack-token manager capping simultaneous regular attackers per player (default 2).

@export var max_tokens_per_player: int = 2
@export var token_timeout_sec: float = 3.2

var _grants: Dictionary = {}
var _clock: float = 0.0


func _physics_process(delta: float) -> void:
	_clock += delta
	_prune_all()


func request_token(enemy: FighterBase, target: FighterBase) -> bool:
	if enemy == null or target == null or enemy.is_dead or target.is_dead:
		return false
	var target_id: int = target.get_instance_id()
	var enemy_id: int = enemy.get_instance_id()
	_prune_target(target_id)

	var list: Array = _grants.get(target_id, []) as Array
	for entry_variant: Variant in list:
		var entry: Dictionary = entry_variant as Dictionary
		if int(entry["enemy_id"]) == enemy_id:
			return true

	if list.size() >= max_tokens_per_player:
		return false

	list.append({
		"enemy_id": enemy_id,
		"enemy": enemy,
		"expires_at": _clock + token_timeout_sec,
	})
	_grants[target_id] = list
	return true


func renew_token(enemy: FighterBase, target: FighterBase) -> bool:
	if enemy == null or target == null or enemy.is_dead or target.is_dead:
		return false
	var target_id: int = target.get_instance_id()
	var enemy_id: int = enemy.get_instance_id()
	_prune_target(target_id)
	var list: Array = _grants.get(target_id, []) as Array
	for entry_variant: Variant in list:
		var entry: Dictionary = entry_variant as Dictionary
		if int(entry["enemy_id"]) == enemy_id:
			entry["expires_at"] = _clock + token_timeout_sec
			return true
	return request_token(enemy, target)


func release_token(enemy: FighterBase) -> void:
	if enemy == null:
		return
	var enemy_id: int = enemy.get_instance_id()
	for target_key: Variant in _grants.keys():
		var list: Array = _grants[target_key] as Array
		var kept: Array = []
		for entry_variant: Variant in list:
			var entry: Dictionary = entry_variant as Dictionary
			if int(entry["enemy_id"]) != enemy_id:
				kept.append(entry)
		_grants[target_key] = kept


func has_token(enemy: FighterBase) -> bool:
	if enemy == null:
		return false
	_prune_all()
	var enemy_id: int = enemy.get_instance_id()
	for target_key: Variant in _grants.keys():
		var list: Array = _grants[target_key] as Array
		for entry_variant: Variant in list:
			var entry: Dictionary = entry_variant as Dictionary
			if int(entry["enemy_id"]) == enemy_id:
				return true
	return false


func get_active_attacker_count(target: FighterBase) -> int:
	if target == null:
		return 0
	var target_id: int = target.get_instance_id()
	_prune_target(target_id)
	var list: Array = _grants.get(target_id, []) as Array
	return list.size()


func get_flank_slot_offset(enemy: FighterBase, target: FighterBase, base_dist: float) -> Vector2:
	var slot_seed: int = abs(enemy.get_instance_id()) % 6
	var side: float = 1.0 if (slot_seed % 2 == 0) else -1.0
	var angle_band: float = float((slot_seed / 2) - 1) * 48.0
	var strafe_wave: float = sin(_clock * 1.8 + float(slot_seed)) * 24.0
	return Vector2(side * (base_dist + absf(strafe_wave) * 0.5), angle_band + strafe_wave * 0.65)


func _prune_all() -> void:
	for target_key: Variant in _grants.keys():
		_prune_target(int(target_key))


func _prune_target(target_id: int) -> void:
	if not _grants.has(target_id):
		return
	var list: Array = _grants[target_id] as Array
	var kept: Array = []
	for entry_variant: Variant in list:
		var entry: Dictionary = entry_variant as Dictionary
		var enemy_ref: Variant = entry.get("enemy", null)
		var expires_at: float = float(entry.get("expires_at", 0.0))
		if enemy_ref != null and is_instance_valid(enemy_ref) and not (enemy_ref as FighterBase).is_dead and expires_at > _clock:
			kept.append(entry)
	_grants[target_id] = kept
