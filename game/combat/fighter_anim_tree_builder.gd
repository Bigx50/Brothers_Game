class_name FighterAnimTreeBuilder
extends RefCounted
## Builds a deterministic AnimationNodeStateMachine for AnimationTree from animation_manifest.json.


static func configure_tree(anim_tree: AnimationTree, anim_player: AnimationPlayer, actor_id: String) -> bool:
	if anim_tree == null or anim_player == null:
		return false
	var spec: Dictionary = AnimClipSpec.get_actor_spec(actor_id)
	var clips: Dictionary = spec.get("clips", {}) as Dictionary
	if clips.is_empty():
		return false

	var sm: AnimationNodeStateMachine = AnimationNodeStateMachine.new()
	var idx: int = 0
	for clip_var: Variant in clips.keys():
		var clip_name: String = String(clip_var)
		if not anim_player.has_animation(StringName(clip_name)):
			continue
		var node_anim: AnimationNodeAnimation = AnimationNodeAnimation.new()
		node_anim.animation = StringName(clip_name)
		var col: int = idx % 4
		var row: int = idx / 4
		sm.add_node(StringName(clip_name), node_anim, Vector2(float(col) * 200.0, float(row) * 90.0))
		idx += 1

	if sm.has_node(&"idle"):
		var start_tr: AnimationNodeStateMachineTransition = AnimationNodeStateMachineTransition.new()
		start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
		sm.add_transition(&"Start", &"idle", start_tr)

		# Auto-return one-shot recovery clips cleanly back to idle when finished
		for auto_ret: String in ["hurt_light", "hurt_armor", "hurt_stagger", "getup", "enrage_half_hp"]:
			if sm.has_node(StringName(auto_ret)):
				var ret_tr: AnimationNodeStateMachineTransition = AnimationNodeStateMachineTransition.new()
				ret_tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
				ret_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
				ret_tr.xfade_time = 0.0
				sm.add_transition(StringName(auto_ret), &"idle", ret_tr)

	anim_tree.tree_root = sm
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	anim_tree.active = true
	return true
