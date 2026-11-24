extends Node3D

@onready var device_model: EggCrackingMovement = $Object
@onready var mixing: MixingMovement = $Mixing
@onready var progress_bar: ProgressBar = %MixProgress
@onready var switch_button: Button = %SwitchTest


func _ready() -> void:
	reset_test()


func apply_motion(data: Dictionary) -> void:
	if mixing.visible:
		mixing.apply_motion(data)
	else:
		device_model.apply_motion(data)


func _switch_test() -> void:
	mixing.visible = not mixing.visible
	device_model.visible = not mixing.visible
	reset_test()


func _on_mix_progress_changed(count: int, required: int) -> void:
	progress_bar.max_value = required
	progress_bar.value = count
	$Mixing/SpoonPivot.rotation.y = TAU * count / required
	%MixCount.text = "%d/%d" % [count, required]
	_update_feedback()


func _on_mixing_finished() -> void:
	_update_feedback()


func _on_egg_cracked(_data: Dictionary) -> void:
	_update_feedback()
	_set_object_color(Color(1.0, 0.7, 0.15))


func reset_test() -> void:
	if mixing.visible:
		mixing.reset_movement()
	else:
		device_model.reset_movement()
		_set_object_color(Color(0.9, 0.92, 1.0))
	_update_feedback()


func _on_flick_progress_changed(count: int, required: int) -> void:
	if not device_model.visible:
		return
	%EggCount.text = "%d/%d" % [count, required]
	%EggWindow.text = "%.1f" % device_model.flick_window_seconds
	_update_feedback()


func _update_feedback() -> void:
	%MixFeedback.visible = mixing.visible
	%EggFeedback.visible = device_model.visible
	%MixActive.visible = not mixing.is_mixed
	%MixComplete.visible = mixing.is_mixed
	%EggActive.visible = not device_model.is_cracked
	%EggComplete.visible = device_model.is_cracked
	%YawHint.visible = mixing.mixing_axis == "yaw"
	%RollHint.visible = mixing.mixing_axis == "roll"


func _set_object_color(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	($Object as MeshInstance3D).material_override = material


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_R:
			reset_test()
			get_viewport().set_input_as_handled()
