extends Node3D
## Open under ConnectionManager to receive the existing parsed MUGIC packets.

signal back_requested

const KitchenStation = preload("res://scripts/Kitchen/KitchenStation.gd")

@export var stations: Array[KitchenStation] = []
@export var start_station := 1
@export_range(12.0, 90.0, 1.0) var swipe_degrees := 35.0
@export_range(0.1, 2.0, 0.05) var transition_seconds := 0.5
@export_range(0.0, 60.0, 1.0) var horizontal_look_degrees := 20.0
@export_range(0.0, 45.0, 1.0) var vertical_look_degrees := 15.0
@export_range(5.0, 180.0, 5.0) var look_speed_degrees := 80.0

var station_index := 0
var _swipe_armed := false
var _transition: Tween
var _active_view: SubViewportContainer

@onready var camera_rig: Node3D = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var motion_input = $MotionInput


func _ready() -> void:
	motion_input.look_mode = true
	motion_input.set_neutral_pose(Vector3.ZERO)
	if not stations.is_empty():
		station_index = clampi(start_station, 0, stations.size() - 1)
		camera_rig.global_transform = stations[station_index].global_transform
	%ExitTest.visible = not back_requested.get_connections().is_empty()
	_update_controls()


func apply_motion(data: Dictionary) -> void:
	if _active_view != null:
		stations[station_index].minigame.apply_motion(data)
		return
	motion_input.apply_motion(data)
	if not motion_input.armed:
		_swipe_armed = false
		return
	if _transition != null:
		return
	var yaw: float = motion_input.angles.y
	if absf(yaw) <= motion_input.dead_zone_degrees:
		_swipe_armed = true
	elif _swipe_armed and absf(yaw) >= swipe_degrees:
		_swipe_armed = false
		# Positive yaw looks left. The exported inversion mirrors that convention.
		var step := -int(signf(yaw))
		move_station(-step if motion_input.invert_yaw else step)


func clear_motion() -> void:
	motion_input.disconnect_motion()
	_swipe_armed = false


func _process(delta: float) -> void:
	motion_input.tick(delta)
	if not motion_input.armed:
		_swipe_armed = false
	if _active_view != null:
		return
	var target := Vector2.ZERO
	if _transition == null:
		var keyboard := Vector2(
			float(Input.is_physical_key_pressed(KEY_J)) - float(Input.is_physical_key_pressed(KEY_L)),
			float(Input.is_physical_key_pressed(KEY_I)) - float(Input.is_physical_key_pressed(KEY_K))
		)
		target = (motion_input.look + keyboard).clamp(Vector2(-1, -1), Vector2.ONE)
	var angles := camera.rotation_degrees
	var turn := look_speed_degrees * delta
	angles.x = move_toward(angles.x, target.y * vertical_look_degrees, turn)
	angles.y = move_toward(angles.y, target.x * horizontal_look_degrees, turn)
	camera.rotation_degrees = angles


func move_station(step: int) -> void:
	if _active_view != null or _transition != null or stations.size() < 2:
		return
	var next := wrapi(station_index + step, 0, stations.size())
	station_index = next
	_swipe_armed = false
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition.tween_property(camera_rig, "global_transform",
		stations[next].global_transform, transition_seconds)
	_transition.finished.connect(_on_station_arrived)
	_update_controls()


func _on_station_arrived() -> void:
	_transition = null
	_update_controls()


func _update_controls() -> void:
	var has_station := not stations.is_empty()
	%StationName.text = stations[station_index].display_name if has_station else "No stations"
	var moving_unavailable := _transition != null or stations.size() < 2
	%Previous.disabled = moving_unavailable
	%Next.disabled = moving_unavailable
	var can_play := has_station and stations[station_index].minigame != null
	%Play.disabled = _transition != null or not can_play
	%Play.text = "Play " + stations[station_index].activity_name if can_play else "No minigame assigned"


func _on_play_pressed() -> void:
	if _active_view != null or %Play.disabled:
		return
	var minigame := stations[station_index].minigame
	_active_view = minigame.get_viewport().get_parent() as SubViewportContainer
	clear_motion()
	%StationHUD.hide()
	%ExitTest.hide()
	%ReturnToStation.show()
	_active_view.process_mode = Node.PROCESS_MODE_INHERIT
	_active_view.show()
	minigame.restart()


func _on_back_pressed() -> void:
	if _active_view == null:
		back_requested.emit()
		return
	_active_view.hide()
	_active_view.process_mode = Node.PROCESS_MODE_DISABLED
	_active_view = null
	camera.rotation_degrees = Vector3.ZERO
	clear_motion()
	%ReturnToStation.hide()
	%StationHUD.show()
	%ExitTest.visible = not back_requested.get_connections().is_empty()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code == KEY_ESCAPE:
		_on_back_pressed()
	elif _active_view != null:
		return
	else:
		match code:
			KEY_LEFT:
				move_station(-1)
			KEY_RIGHT:
				move_station(1)
			KEY_ENTER, KEY_KP_ENTER:
				_on_play_pressed()
			KEY_C:
				motion_input.recenter()
				_swipe_armed = false
			_:
				return
	get_viewport().set_input_as_handled()
