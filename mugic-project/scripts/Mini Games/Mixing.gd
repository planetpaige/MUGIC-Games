extends MixingMovement
## Standalone mixing scene. Reuses the same gesture rules as Joy's testing scene.
## Forward parsed packets to apply_motion() and listen for mixing_finished.


func _ready() -> void:
	restart()


func restart() -> void:
	reset_movement()


func _on_mix_progress_changed(count: int, required: int) -> void:
	%MixProgress.max_value = required
	%MixProgress.value = count
	$SpoonPivot.rotation.y = TAU * count / required
	%MixCount.text = "%d/%d" % [count, required]
	_update_feedback()


func _on_mixing_finished() -> void:
	_update_feedback()


func _update_feedback() -> void:
	%MixActive.visible = not is_mixed
	%MixComplete.visible = is_mixed
	%YawHint.visible = mixing_axis == "yaw"
	%RollHint.visible = mixing_axis == "roll"


func _unhandled_key_input(event: InputEvent) -> void:
	if keyboard_enabled and _accepts_input() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_R:
			reset_movement()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_key_input(event)
