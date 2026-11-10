extends Node3D

@onready var device_model: EggCrackingMovement = $Object
@onready var status_label: Label = $TestUI/Panel/VBox/Status


func _ready() -> void:
	device_model.egg_cracked.connect(_on_egg_cracked)
	device_model.flick_progress_changed.connect(_on_flick_progress_changed)
	$TestUI/Panel/VBox/ResetButton.pressed.connect(reset_test)
	reset_test()


func apply_motion(data: Dictionary) -> void:
	device_model.apply_motion(data)


func _on_egg_cracked(_data: Dictionary) -> void:
	status_label.text = "Egg cracked! Press R or Reset egg to try again."
	_set_object_color(Color(1.0, 0.7, 0.15))


func reset_test() -> void:
	device_model.reset_movement()
	_set_object_color(Color(0.9, 0.92, 1.0))


func _on_flick_progress_changed(count: int, required: int) -> void:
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
