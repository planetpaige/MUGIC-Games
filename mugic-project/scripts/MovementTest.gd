extends Node3D

@onready var device_model: EggCrackingMovement = $Object
@onready var mixing: MixingMovement = $Mixing
@onready var status_label: Label = $TestUI/Panel/VBox/Status
@onready var progress_bar: ProgressBar = $TestUI/Panel/VBox/MixProgress
@onready var switch_button: Button = $TestUI/Panel/VBox/SwitchTest


func _ready() -> void:
	device_model.egg_cracked.connect(_on_egg_cracked)
	device_model.flick_progress_changed.connect(_on_flick_progress_changed)
	mixing.mix_progress_changed.connect(_on_mix_progress_changed)
	mixing.mixing_finished.connect(_on_mixing_finished)
	switch_button.pressed.connect(_switch_test)
	$TestUI/Panel/VBox/ResetButton.pressed.connect(reset_test)
	reset_test()


func apply_motion(data: Dictionary) -> void:
	if mixing.visible:
		mixing.apply_motion(data)
	else:
		device_model.apply_motion(data)


func _switch_test() -> void:
	mixing.visible = not mixing.visible
	device_model.visible = not mixing.visible
	progress_bar.visible = mixing.visible
	$TestUI/Panel/VBox/Title.text = "Mixing" if mixing.visible else "Egg cracking"
	$TestUI/Panel/VBox/ResetButton.text = "Reset mix (R)" if mixing.visible else "Reset egg (R)"
	switch_button.text = "Try egg cracking" if mixing.visible else "Try mixing"
	reset_test()


func _on_mix_progress_changed(count: int, required: int) -> void:
	progress_bar.max_value = required
	progress_bar.value = count
	$Mixing/SpoonPivot.rotation.y = TAU * count / required
	status_label.text = "Strokes: %d/%d — %s left and right, or tap Space." % [
		count, required, mixing.mixing_axis.capitalize()
	]


func _on_mixing_finished() -> void:
	status_label.text = "Batter mixed! Press R to mix again."


func _on_egg_cracked(_data: Dictionary) -> void:
	status_label.text = "Egg cracked! Press R or Reset egg to try again."
	_set_object_color(Color(1.0, 0.7, 0.15))


func reset_test() -> void:
	if mixing.visible:
		mixing.reset_movement()
	else:
		device_model.reset_movement()
		_set_object_color(Color(0.9, 0.92, 1.0))


func _on_flick_progress_changed(count: int, required: int) -> void:
	if not device_model.visible:
		return
	status_label.text = "Flicks: %d/%d - flick MUGIC or press Space %d times within %.1fs." % [
		count, required, required, device_model.flick_window_seconds
	]


func _set_object_color(color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	($Object as MeshInstance3D).material_override = material


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_R:
			reset_test()
			get_viewport().set_input_as_handled()
