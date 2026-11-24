extends SceneTree
## Godot --headless --path mugic-project --script res://tests/test_kitchen_movement.gd
## Uses the production connection scene and parser with Bluetooth startup disabled.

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


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame
	await process_frame


func _key(code: Key, pressed := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	await process_frame


func _sample(pitch := 0.0, yaw := 0.0, roll := 0.0) -> Dictionary:
	return {"pitch": pitch, "yaw": yaw, "roll": roll}


func _test_mapping() -> void:
	var mapping = load("res://scripts/MugicPlayerInput.gd").new()
	root.add_child(mapping)
	mapping.apply_motion(_sample(15, 175, -10))
	_check(mapping.armed and mapping.movement == Vector2.ZERO, "First packet must establish a neutral pose")
	mapping.apply_motion(_sample(15, -175, -10))
	_check(mapping.look == Vector2.ZERO, "Ten degrees across the angle seam must stay in the dead zone")
	mapping.apply_motion(_sample(15, -165, -10))
	_check(is_equal_approx(mapping.look.x, 0.5), "Twenty degrees across the seam must give half turn speed")
	mapping.recenter()
	_check(mapping.look == Vector2.ZERO, "Recenter must immediately stop turning")
	# Establish a zero reference for the directional cases.
	mapping.disconnect_motion()
	mapping.recenter()
	mapping.apply_motion(_sample())
	var cases := [
		[_sample(-30), Vector2(0, -1), Vector2.ZERO],
		[_sample(30), Vector2(0, 1), Vector2.ZERO],
		[_sample(0, 0, -30), Vector2(-1, 0), Vector2.ZERO],
		[_sample(0, 0, 30), Vector2(1, 0), Vector2.ZERO],
		[_sample(0, 30), Vector2.ZERO, Vector2(1, 0)],
		[_sample(0, -30), Vector2.ZERO, Vector2(-1, 0)],
		[_sample(-90), Vector2(0, -1), Vector2.ZERO]
	]
	for item in cases:
		mapping.apply_motion(item[0])
		_check(mapping.movement.is_equal_approx(item[1]) and mapping.look.is_equal_approx(item[2]),
			"Pitch/roll/yaw must map to the expected walking and turning direction")
	mapping.apply_motion(_sample(-30, 30, 30))
	_check(is_equal_approx(mapping.movement.length(), 1.0), "Diagonal input must be limited to full walking speed")
	mapping.invert_pitch = true
	mapping.invert_roll = true
	mapping.invert_yaw = true
	mapping.tick(0.0)
	_check(mapping.movement.x < 0 and mapping.movement.y > 0 and mapping.look.x < 0,
		"Each axis inversion must affect its output")
	mapping.invert_pitch = false
	mapping.invert_roll = false
	mapping.invert_yaw = false
	mapping.toggle_mode()
	_check(mapping.look_mode and mapping.movement == Vector2.ZERO and mapping.look == Vector2.ZERO,
		"Switching modes must immediately clear old movement")
	mapping.apply_motion(_sample(-30))
	_check(not mapping.armed and mapping.look == Vector2.ZERO, "Mode switch must wait for neutral")
	mapping.apply_motion(_sample())
	mapping.apply_motion(_sample(30, -30, 30))
	_check(mapping.movement == Vector2.ZERO and mapping.look.is_equal_approx(Vector2(-1, 1)),
		"Look mode must use pitch/yaw and keep walking stopped")
	mapping.tick(0.6)
	_check(not mapping.armed and mapping.look == Vector2.ZERO, "Missing packets must stop continuous turning")
	mapping.apply_motion(_sample(30))
	_check(not mapping.armed, "Resuming while tilted must wait for neutral")
	mapping.apply_motion(_sample())
	mapping.apply_motion(_sample(30))
	_check(mapping.look.y == 1, "Neutral must rearm a resumed stream")
	mapping.tick(0.2)
	mapping.apply_motion({"pitch": 30})
	mapping.apply_motion(_sample(NAN))
	_check(is_equal_approx(mapping.sample_age, 0.2), "Malformed packets must not refresh the stream timeout")
	mapping.disconnect_motion()
	_check(mapping.look == Vector2.ZERO and mapping.movement == Vector2.ZERO,
		"Disconnect must stop both outputs immediately")
	mapping.free()


func _feed_for(mapping, sample: Dictionary, frames: int) -> void:
	for frame in range(frames):
		mapping.apply_motion(sample)
		mapping.tick(0.1)


func _test_auto_recalibration() -> void:
	var mapping = load("res://scripts/MugicPlayerInput.gd").new()
	root.add_child(mapping)
	_check(mapping.auto_recalibration_seconds == 3.0, "Automatic recalibration must default to three seconds")
	mapping.apply_motion(_sample())
	_feed_for(mapping, _sample(-30), 29)
	_check(mapping.movement.y == -1.0, "Held tilt must continue moving before the interval expires")
	mapping.apply_motion(_sample(-30))
	mapping.tick(0.11)
	_check(mapping.angles == Vector3.ZERO and mapping.movement == Vector2.ZERO,
		"The three-second interval must make the current tilted pose neutral")
	_feed_for(mapping, _sample(-60), 29)
	_check(mapping.movement.y == -1.0, "Movement must use the new neutral pose after automatic recalibration")
	mapping.apply_motion(_sample(-60))
	mapping.tick(0.11)
	_check(mapping.movement == Vector2.ZERO, "Automatic recalibration must repeat")

	_feed_for(mapping, _sample(-80), 20)
	mapping.recenter()
	_feed_for(mapping, _sample(-110), 20)
	_check(mapping.movement.y == -1.0, "Manual recentering must restart the full automatic interval")
	_feed_for(mapping, _sample(-110), 11)
	_check(mapping.movement == Vector2.ZERO, "Automatic recalibration must resume after manual recentering")

	mapping.auto_recalibration_seconds = 0.0
	_feed_for(mapping, _sample(-140), 40)
	_check(mapping.movement.y == -1.0, "Zero interval must disable automatic recalibration")
	mapping.auto_recalibration_seconds = 0.5
	_feed_for(mapping, _sample(-140), 4)
	_check(mapping.movement.y == -1.0, "Changing the interval must start a new countdown")
	mapping.apply_motion(_sample(-140))
	mapping.tick(0.11)
	_check(mapping.movement == Vector2.ZERO, "The changed interval must take effect")

	_feed_for(mapping, _sample(-170), 4)
	mapping.tick(1.0)
	_check(mapping.angles.x == -30.0 and not mapping.armed,
		"Stale data must stop movement without recalibrating its last tilted pose")
	mapping.apply_motion(_sample(-140))
	_feed_for(mapping, _sample(-170), 4)
	_check(mapping.movement.y == -1.0, "A recovered stream must receive a fresh countdown")
	mapping.disconnect_motion()
	mapping.tick(10.0)
	_check(mapping.sample_age == INF and mapping.angles.x == -30.0,
		"Disconnected input must never trigger automatic recalibration")
	mapping.recenter()
	mapping.apply_motion(_sample())
	mapping.toggle_mode()
	mapping.apply_motion(_sample())
	_feed_for(mapping, _sample(30, 30), 6)
	_check(mapping.look == Vector2.ZERO and mapping.angles == Vector3.ZERO,
		"Automatic recalibration must also reset Look-mode camera input")
	mapping.free()


func _run() -> void:
	_test_mapping()
	_test_auto_recalibration()
	var main = load("res://scenes/ConnectionManager.tscn").instantiate()
	main.set_script(OfflineConnection)
	root.add_child(main)
	# Both role handlers and the kitchen button must survive merging this scene.
	# call_local RPCs exercise local role changes without starting a network peer.
	main.add_player(1)
	var role_player = main.preview_ui.get_node("1")
	main.get_node("PreviewUI/Area1").area_entered.emit(role_player.get_node("Area2D"))
	_check(role_player.get_node("Label").text == "one", "Role area one must retain its connected handler")
	main.get_node("PreviewUI/Area2").area_entered.emit(role_player.get_node("Area2D"))
	_check(role_player.get_node("Label").text == "two", "Role area two must retain its connected handler")
	role_player.free()
	var neutral_packet := PackedFloat32Array([0, 0, 1, 0, 0, 0])
	main.mugic.process_packet(neutral_packet)
	main.get_node("ControllerConnectionUI/KitchenTest").pressed.emit()
	var kitchen = main.kitchen_test
	var player = kitchen.get_node("KitchenPlayer")
	var mapping = player.motion_input
	_check(kitchen.get_node("Controls/HUD") is Control
		and kitchen.get_node("Controls/HUD").owner == kitchen,
		"Kitchen UI must be owned by the kitchen scene for direct editor changes")
	_check(player.find_children("*", "Control", true, false).is_empty(),
		"Reusable player scene must work independently of the kitchen UI")
	kitchen.get_node("%WalkMode").text = "Edited walk label"
	kitchen.get_node("%Mode").text = "Edited mode button"
	kitchen.get_node("%RecalibrationOff").text = "Disabled"
	var interval: HSlider = kitchen.get_node("%RecalibrationInterval")
	_check(interval.value == 3.0, "Kitchen UI must show the default recalibration interval")
	interval.value = 0.0
	_check(mapping.auto_recalibration_seconds == 0.0
		and kitchen.get_node("%RecalibrationOff").visible,
		"The live setting must disable recalibration and show Off")
	interval.value = 5.0
	_check(mapping.auto_recalibration_seconds == 5.0, "The live setting must update the mapper")
	interval.value = 3.0
	_check(kitchen.get_parent() == main and not main.connection_ui.visible, "Kitchen button must open gameplay under the live connection manager")
	main._on_kitchen_test_pressed()
	main._on_movement_test_scene_pressed()
	_check(main.kitchen_test == kitchen and not is_instance_valid(main.movement_test),
		"Repeated test opening must keep a single active scene")
	_check(main.motion_updated.get_connections().size() == 1, "Kitchen must subscribe once")
	await _frames(45)
	_check(kitchen.get_node("%WalkMode").text == "Edited walk label"
		and kitchen.get_node("%Mode").text == "Edited mode button"
		and kitchen.get_node("%RecalibrationOff").text == "Disabled",
		"State updates must preserve text authored in Control nodes")
	_check(kitchen.get_node("%Mode").pressed.get_connections().size() == 1,
		"Scene-wired mode button must have one callback")
	_check(player.is_on_floor(), "Player must settle on the kitchen floor")
	_check(root.get_camera_3d() == player.camera, "Kitchen must activate the player camera")
	player.position = Vector3(-3.5, 0.01, 3.5)
	main.motion_updated.emit(main.mugic.process_packet(neutral_packet))
	main.motion_updated.emit(main.mugic.process_packet(PackedFloat32Array([0, 0, 1, 0, -30, 0])))
	var start: Vector3 = player.position
	await _frames(10)
	_check(player.position.z < start.z - 0.2, "Parsed forward tilt must move the actual player")
	_check(player.camera.rotation.x == 0, "Walk-mode pitch must keep the vertical view steady")
	main.motion_updated.emit(main.mugic.process_packet(neutral_packet))
	await _frames(3)
	_check(Vector2(player.velocity.x, player.velocity.z).length() < 0.001, "Returning neutral must stop walking")
	await _key(KEY_M, true, true)
	_check(not mapping.look_mode, "Key repeat must not toggle modes")
	await _key(KEY_M)
	await _key(KEY_M, false)
	_check(mapping.look_mode, "M must switch to Look mode")
	await _frames(1)
	_check(kitchen.get_node("%LookMode").visible and not kitchen.get_node("%WalkMode").visible
		and kitchen.get_node("%Mode").text == "Edited mode button",
		"Mode changes must switch scene labels without rewriting button text")
	main.motion_updated.emit(_sample())
	main.motion_updated.emit(_sample(30, 30))
	await _key(KEY_W)
	start = player.position
	await _frames(10)
	await _key(KEY_W, false)
	_check(player.position.distance_to(start) < 0.02, "Look mode must stop keyboard and device walking")
	_check(player.rotation.y > 0.1 and player.camera.rotation.x > 0.1, "Look-mode pitch/yaw must turn the camera")
	await _key(KEY_C)
	await _key(KEY_C, false)
	_check(mapping.angles == Vector3.ZERO and mapping.look == Vector2.ZERO, "C must recenter the current sensor pose")
	kitchen.get_node("%Mode").pressed.emit()
	_check(not mapping.look_mode, "Mode button must return to Walk")
	kitchen.get_node("%InvertPitch").button_pressed = true
	_check(mapping.invert_pitch, "Live inversion checkbox must update the mapping")
	kitchen.get_node("%InvertPitch").button_pressed = false
	mapping.disconnect_motion()
	mapping.recenter()
	main.motion_updated.emit(_sample())
	main.motion_updated.emit(_sample(-30))
	await _frames(40)
	_check(Vector2(player.velocity.x, player.velocity.z).length() < 0.001,
		"A stalled motion stream must stop the actual player")
	main.motion_updated.emit(_sample())
	main.motion_updated.emit(_sample(-30))
	main._on_disconnected()
	_check(mapping.movement == Vector2.ZERO and mapping.sample_age == INF, "Device disconnection must clear the active kitchen input")
	await _key(KEY_D)
	start = player.position
	await _frames(10)
	await _key(KEY_D, false)
	_check(player.position.distance_to(start) > 0.2, "Keyboard movement must remain available without hardware")
	await _key(KEY_R)
	await _key(KEY_R, false)
	_check(player.position.distance_to(player.spawn_transform.origin) < 0.05 and not mapping.armed,
		"R must reset the player and clear sensor movement")

	for cycle in range(3):
		await _key(KEY_ESCAPE)
		await _key(KEY_ESCAPE, false)
		await _frames(2)
		_check(not is_instance_valid(main.kitchen_test) and main.connection_ui.visible,
			"Escape must close the kitchen and restore the connection screen")
		_check(main.motion_updated.get_connections().is_empty(), "Closing must disconnect the kitchen receiver")
		main.get_node("ControllerConnectionUI/KitchenTest").pressed.emit()
		await _frames(2)
		_check(main.motion_updated.get_connections().size() == 1, "Reopening must create exactly one receiver")
		_check(not main.kitchen_test.get_node("KitchenPlayer/MugicInput").look_mode, "Reopening must start in Walk mode")
	main.kitchen_test.get_node("%BackButton").pressed.emit()
	await _frames(2)
	_check(not is_instance_valid(main.kitchen_test), "Back button must close the kitchen")
	main._on_movement_test_scene_pressed()
	_check(is_instance_valid(main.movement_test) and main.motion_updated.get_connections().size() == 1,
		"Existing gesture test must still open after returning from the kitchen")
	main.free()
	print("Kitchen movement tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
