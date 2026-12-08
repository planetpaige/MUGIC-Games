extends SceneTree
## Run: Godot --headless --path mugic-project --script res://tests/test_kitchen_stations.gd

class OfflineConnection:
	extends "res://scripts/ConnectionManager.gd"
	func _ready() -> void:
		pass

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func _feed(main, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	var packet := PackedFloat32Array([0, 0, 1, yaw, pitch, roll])
	main.motion_updated.emit(main.mugic.process_packet(packet))


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	var main = load("res://scenes/TestConnectionManager.tscn").instantiate()
	main.set_script(OfflineConnection)
	root.add_child(main)
	_feed(main)
	var button = main.get_node("ControllerConnectionUI/StationTest")
	button.pressed.emit()
	button.pressed.emit()
	var scene = main.kitchen_test
	_check(scene.stations.size() == 4 and scene.stations[scene.station_index].name == &"Stove",
		"The test must open at the stove with four authored stations")
	_check(main.motion_updated.get_connections().size() == 1 and not main.connection_ui.visible,
		"Opening through the launcher must connect exactly one receiver")
	_check(scene.get_node("%StationHUD").owner == scene, "The station HUD must be editable in the scene")
	scene.set_process(false)
	var timing = scene.stations[1].minigame
	var mixing = scene.stations[3].minigame

	_feed(main, -40.0)
	_check(scene.station_index == 1, "A held yaw at scene entry must wait for neutral")
	_feed(main)
	_feed(main, 0.0, 60.0, 60.0)
	_check(scene.station_index == 1, "Pitch and roll must leave the station selected")
	_feed(main, 25.0, -30.0)
	scene._process(0.05)
	_check(is_equal_approx(scene.camera.rotation_degrees.x, 4.0)
		and is_equal_approx(scene.camera.rotation_degrees.y, -4.0),
		"Small yaw and pitch must look around at the configured speed")
	scene._process(0.25)
	_check(is_equal_approx(scene.camera.rotation_degrees.x, scene.vertical_look_degrees)
		and scene.camera.rotation_degrees.y >= -scene.horizontal_look_degrees,
		"Looking must stay inside the station's angular limits")
	_feed(main)
	scene._process(0.25)
	_check(scene.camera.rotation_degrees.is_zero_approx(), "Neutral must return the camera to center")

	var stove_position: Vector3 = scene.camera_rig.global_position
	_feed(main, -40.0)
	_check(scene.station_index == 0, "A left swipe must select the adjacent station")
	var transition: Tween = scene._transition
	transition.pause()
	transition.custom_step(scene.transition_seconds / 2.0)
	var fridge_position: Vector3 = scene.stations[0].global_position
	_check(scene.camera_rig.global_position.distance_to(stove_position.lerp(fridge_position, 0.5)) < 0.01,
		"The camera must interpolate between station markers")
	_key(KEY_RIGHT)
	_check(scene.station_index == 0, "Station changes must wait for the current transition")
	transition.custom_step(scene.transition_seconds)
	_check(scene.camera_rig.global_position.is_equal_approx(fridge_position),
		"The tween must finish at the selected station")
	_check(scene.get_node("%Play").disabled and not scene.get_node("%Previous").disabled,
		"The unassigned first station must allow Previous and disable Play")
	_feed(main, 40.0)
	_check(scene.station_index == 0, "Yaw must return to neutral before the next swipe")
	_feed(main)
	_feed(main, -40.0)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 3 and scene.camera_rig.global_transform.is_equal_approx(scene.stations[3].global_transform),
		"A left swipe from the first station must tween to the last station")
	_feed(main)
	_feed(main, 40.0)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 0, "A right swipe from the last station must wrap to the first")
	_feed(main)
	_feed(main, 40.0)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 1, "A fresh right swipe must return to the stove")

	_key(KEY_ENTER)
	_check(timing.can_process() and not mixing.can_process(), "Enter at the stove must activate pancake flipping only")
	_key(KEY_SPACE)
	_check(timing.is_finished, "Space must reach the embedded pancake game")
	_key(KEY_R)
	_feed(main)
	_feed(main, 45.0, 30.0)
	_check(timing.is_finished and scene.station_index == 1,
		"Pitch must reach pancake flipping without yaw switching stations")
	_key(KEY_ESCAPE)
	_check(not timing.can_process() and scene.get_node("%StationHUD").visible,
		"Escape must return from pancake flipping to the same station")

	_key(KEY_RIGHT)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 2 and scene.get_node("%Play").disabled,
		"The right arrow must select the unassigned sink")
	_key(KEY_ENTER)
	_check(scene.get_node("%StationHUD").visible, "Enter cannot leave an unassigned station")
	_key(KEY_RIGHT)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 3 and not scene.get_node("%Next").disabled, "The last station must allow Next")
	_key(KEY_RIGHT)
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 0, "The right arrow must also wrap from the last station to the first")
	scene.get_node("%Previous").pressed.emit()
	scene._transition.custom_step(scene.transition_seconds + 0.1)
	_check(scene.station_index == 3, "The Previous button must also wrap from the first station to the last")
	_key(KEY_ENTER)
	_check(mixing.can_process() and mixing.strokes == 0, "Enter at the table must start a fresh mix")
	_feed(main)
	_feed(main, 45.0)
	_check(mixing.strokes == 1 and scene.station_index == 3,
		"A yaw stroke must mix while the station remains selected")
	_key(KEY_SPACE)
	_check(mixing.strokes == 2, "Space must reach the embedded mixing game")
	scene.get_node("%ReturnToStation").pressed.emit()
	_key(KEY_ENTER)
	_check(mixing.strokes == 0, "Reopening mixing must clear the previous progress")
	_key(KEY_ESCAPE)
	_feed(main, -45.0)
	_check(scene.station_index == 3, "A held game gesture must not move stations on return")
	_key(KEY_ESCAPE)
	await process_frame
	_check(main.kitchen_test == null and main.connection_ui.visible
		and main.motion_updated.get_connections().is_empty(),
		"Exiting the test must restore the connection UI and disconnect the receiver")
	button.pressed.emit()
	_check(main.kitchen_test.station_index == 1 and main.motion_updated.get_connections().size() == 1,
		"Reopening must return to the stove with one receiver")
	main.free()
	print("Kitchen station tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
