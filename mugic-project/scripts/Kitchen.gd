extends Node3D
## Build static collisions from the current kitchen layout when the scene starts.

signal back_requested

var keyboard_only := false

@onready var motion_input = $KitchenPlayer/MugicInput


func _ready() -> void:
	%BackButton.visible = not back_requested.get_connections().is_empty()
	%InvertPitch.set_pressed_no_signal(motion_input.invert_pitch)
	%InvertLookPitch.set_pressed_no_signal(motion_input.invert_look_pitch)
	%InvertRoll.set_pressed_no_signal(motion_input.invert_roll)
	%InvertYaw.set_pressed_no_signal(motion_input.invert_yaw)
	%RecalibrationInterval.max_value = maxf(
		%RecalibrationInterval.max_value, motion_input.auto_recalibration_seconds
	)
	%RecalibrationInterval.set_value_no_signal(motion_input.auto_recalibration_seconds)
	_update_ui()
	for group_name in ["Ground", "Walls", "Props"]:
		var group := get_node(group_name)
		var meshes := group.find_children("*", "MeshInstance3D", true, false)
		if group is MeshInstance3D:
			meshes.append(group)
		for mesh: MeshInstance3D in meshes:
			if mesh.mesh != null:
				mesh.create_trimesh_collision()


func _process(_delta: float) -> void:
	_update_ui()


func _update_ui() -> void:
	%WalkMode.visible = not motion_input.look_mode
	%LookMode.visible = motion_input.look_mode
	var waiting: bool = motion_input.sample_age > motion_input.packet_timeout_seconds
	%WaitingStatus.visible = waiting and not keyboard_only
	%KeyboardStatus.visible = keyboard_only
	%LiveStatus.visible = not waiting and motion_input.armed
	%NeutralStatus.visible = not waiting and not motion_input.armed
	%PitchValue.text = "%.1f" % motion_input.angles.x
	%RollValue.text = "%.1f" % motion_input.angles.z
	%YawValue.text = "%.1f" % motion_input.angles.y
	var seconds: float = motion_input.auto_recalibration_seconds
	%RecalibrationOff.visible = seconds == 0.0
	%RecalibrationNumber.visible = seconds > 0.0
	%RecalibrationValue.text = "%.1f" % seconds


func _on_back_requested() -> void:
	back_requested.emit()


func _on_invert_pitch_toggled(enabled: bool) -> void:
	motion_input.invert_pitch = enabled
	motion_input.stop()


func _on_invert_look_pitch_toggled(enabled: bool) -> void:
	motion_input.invert_look_pitch = enabled
	motion_input.stop()


func _on_invert_roll_toggled(enabled: bool) -> void:
	motion_input.invert_roll = enabled
	motion_input.stop()


func _on_invert_yaw_toggled(enabled: bool) -> void:
	motion_input.invert_yaw = enabled
	motion_input.stop()


func _on_recalibration_interval_changed(seconds: float) -> void:
	motion_input.auto_recalibration_seconds = seconds
	_update_ui()


func apply_motion(data: Dictionary) -> void:
	if not keyboard_only:
		$KitchenPlayer.apply_motion(data)


func clear_motion() -> void:
	$KitchenPlayer/MugicInput.disconnect_motion()
