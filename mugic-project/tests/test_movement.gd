extends SceneTree
## Run: Godot --headless --path mugic-project --script res://tests/test_movement.gd

# Exercise the real connection scene/routing without starting the Bluetooth adapter.
class OfflineConnection:
	extends "res://scripts/ConnectionManager.gd"
	func _ready() -> void:
		pass

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func _key(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	await process_frame
	event = InputEventKey.new()
	event.physical_keycode = code
	Input.parse_input_event(event)


func _wait_ms(duration: int) -> void:
	var deadline := Time.get_ticks_msec() + duration
	while Time.get_ticks_msec() < deadline:
		await process_frame


func _test_mixing(main, scene) -> void:
	var mix: MixingMovement = scene.mixing
	var finished := [0]
	mix.mixing_finished.connect(func(): finished[0] += 1)
	_check(scene.get_node("TestUI/HUD") is Control
		and scene.get_node("TestUI/HUD").owner == scene,
		"Joy's UI must be directly editable Control nodes")
	scene.get_node("%MixComplete").text = "Edited mixing completion"
	scene.get_node("%ResetButton").text = "Edited reset button"
	scene.get_node("%MixFeedback/Title").text = "Edited mixing title"
	_check(scene.switch_button.pressed.get_connections().size() == 1,
		"Scene-wired switch button must have one callback")
	_check(mix.visible and scene.progress_bar.value == 0, "Joy's scene must open ready to mix")
	var threshold := mix.stroke_degrees
	var start := 180.0 - threshold * 0.25
	# Cross the +/-180 seam, flick, and change roll while yaw only jitters.
	for fraction: float in [0.0, 0.2, 0.4, 0.1, 0.0]:
		var yaw := wrapf(start + fraction * threshold, -180.0, 180.0)
		main.motion_updated.emit({"yaw": yaw, "roll": yaw, "flick": fraction == 0.2})
	_check(mix.strokes == 0, "Jitter, wraparound and unrelated flicks must not mix")
	for fraction: float in [0.5, 1.0, 1.5, 2.0]:
		main.motion_updated.emit({"yaw": wrapf(start + fraction * threshold, -180.0, 180.0)})
	_check(mix.strokes == 1, "Slow travel across wrap and continuing one way must count once")
	main.motion_updated.emit({"yaw": wrapf(start + 1.25 * threshold, -180.0, 180.0)})
	_check(mix.strokes == 1, "Short return from the turning point must not count")
	main.motion_updated.emit({"yaw": wrapf(start + threshold, -180.0, 180.0)})
	_check(mix.strokes == 2 and scene.progress_bar.value == 2, "A full reverse stroke must update the bar")

	await _key(KEY_R)
	# Deliver synthetic sensor samples through the existing parser and scene signal.
	for sample in range(mix.required_strokes + 2):
		var yaw := -threshold - 1.0 if sample % 2 else 0.0
		var packet := PackedFloat32Array([0, 0, 1, yaw, 0, 0])
		main.motion_updated.emit(main.mugic.process_packet(packet))
	_check(finished[0] == 1 and mix.is_mixed, "Alternating parsed yaw must complete once")
	_check(scene.progress_bar.ratio == 1.0 and scene.get_node("%MixComplete").is_visible_in_tree(),
		"Completion must fill the progress bar and update the message")
	_check(scene.get_node("%MixComplete").text == "Edited mixing completion",
		"Completion must show the scene-authored label")
	_check(not scene.device_model.is_cracked, "Mixing must leave the hidden egg alone")

	for cycle in range(3):
		scene.get_node("%ResetButton").pressed.emit()
		await _key(KEY_SPACE, true)
		_check(mix.strokes == 0 and not mix.is_mixed, "Restart must clear progress and ignore key repeat")
		for stroke in range(mix.required_strokes + 1):
			await _key(KEY_SPACE)
		_check(mix.strokes == mix.required_strokes and finished[0] == cycle + 2,
			"Keyboard must complete once per mix and stop at the target")

	mix.mixing_axis = "roll"
	scene.reset_test()
	main.motion_updated.emit({"roll": 80, "yaw": 0})
	main.motion_updated.emit({"roll": 80, "yaw": 100})
	_check(mix.strokes == 0, "Reset must rebaseline and the roll setting must ignore yaw")
	main.motion_updated.emit({"roll": 80.0 - threshold - 1.0})
	_check(mix.strokes == 1, "Configured roll stroke must count")
	scene.switch_button.pressed.emit()
	_check(not mix.visible and not scene.progress_bar.is_visible_in_tree(), "Switch must show egg controls")
	scene.switch_button.pressed.emit()
	_check(mix.visible and mix.strokes == 0, "Reopening mixing must start fresh")
	_check(scene.get_node("%ResetButton").text == "Edited reset button"
		and scene.get_node("%MixFeedback/Title").text == "Edited mixing title",
		"Switching activities must preserve editor-authored text")
	scene.switch_button.pressed.emit()


func _test_standalone_mixing() -> void:
	var scene = load("res://scenes/mini games/Mixing.tscn").instantiate()
	root.add_child(scene)
	var completions := [0]
	scene.mixing_finished.connect(func(): completions[0] += 1)
	_check(scene is MixingMovement, "Standalone scene must reuse the existing mixing rules")
	_check(scene.stroke_degrees == 25.0 and scene.required_strokes == 6,
		"Standalone mixing must keep Joy's tuning")
	for path in ["Bowl", "Batter", "SpoonPivot/Spoon", "Camera3D", "DirectionalLight3D", "TestUI/HUD"]:
		_check(scene.has_node(path), "Standalone mixing must include " + path)
	_check(scene.get_node("TestUI/HUD").owner == scene, "Mixing UI must remain editable in the scene")
	scene.get_node("%MixComplete").text = "Edited standalone completion"
	for cycle in range(3):
		scene.get_node("%ResetButton").pressed.emit()
		_check(scene.strokes == 0 and not scene.is_mixed
			and scene.get_node("%MixProgress").value == 0, "Reset must clear standalone progress")
		await _key(KEY_SPACE, true)
		_check(scene.strokes == 0, "Standalone mixing must ignore key repeat")
		for stroke in range(scene.required_strokes):
			await _key(KEY_SPACE)
		await _key(KEY_SPACE)
		_check(scene.is_mixed and completions[0] == cycle + 1,
			"Standalone keyboard mixing must complete exactly once per run")
		_check(scene.get_node("%MixProgress").ratio == 1.0
			and scene.get_node("%MixComplete").is_visible_in_tree()
			and scene.get_node("%MixComplete").text == "Edited standalone completion",
			"Standalone completion must preserve scene-authored feedback")
	await _key(KEY_R)
	_check(scene.strokes == 0 and not scene.is_mixed, "R must reset standalone mixing")
	_check(scene.mix_progress_changed.get_connections().size() == 1
		and scene.get_node("%ResetButton").pressed.get_connections().size() == 1,
		"Restarts must preserve exactly one progress/reset callback")

	scene.mixing_axis = "roll"
	scene.reset_movement()
	_check(scene.get_node("%RollHint").is_visible_in_tree()
		and not scene.get_node("%YawHint").visible, "Standalone UI must reflect the selected roll axis")
	var parser := MugicParser.new()
	root.add_child(parser)
	for sample in range(scene.required_strokes + 2):
		var roll := -30.0 if sample % 2 else 0.0
		scene.apply_motion(parser.process_packet(PackedFloat32Array([0, 0, 1, 0, 0, roll])))
	_check(scene.is_mixed and completions[0] == 4, "Parsed motion must complete standalone mixing once")
	parser.free()
	scene.free()


func _test_standalone_egg_cracking() -> void:
	var scene = load("res://scenes/mini games/EggCracking.tscn").instantiate()
	root.add_child(scene)
	var egg: EggCrackingMovement = scene.egg
	var completions := [0]
	scene.egg_cracked.connect(func(_data): completions[0] += 1)
	_check(egg.required_flicks == 1 and egg.flick_window_seconds == 3.0,
		"Standalone jolt test must copy Joy's one-flick configuration")
	for path in ["Object", "Object/ShellLeft", "Object/ShellRight", "Contents/White", "Contents/Yolk",
			"Pan", "AnimationPlayer", "Object/RigidBody3D/CollisionShape3D", "Camera3D", "DirectionalLight3D", "TestUI/HUD"]:
		_check(scene.has_node(path), "Standalone jolt test must include " + path)
	_check(scene.get_node("TestUI/HUD").owner == scene, "Jolt feedback must remain editor-owned")
	var camera_rotation: Vector3 = scene.get_node("Camera3D").rotation
	scene.apply_motion({"pitch": 10.0, "yaw": 20.0, "roll": -30.0, "flick": false})
	_check(egg.rotation_degrees.is_equal_approx(Vector3(10, 20, -30)),
		"Parsed orientation must rotate the jolt placeholder")
	_check(scene.get_node("Camera3D").rotation == camera_rotation,
		"Device orientation must preserve the standalone camera view")
	scene.get_node("%EggComplete").text = "Edited jolt completion"
	for cycle in range(3):
		scene.get_node("%ResetButton").pressed.emit()
		_check(not egg.is_cracked and scene.get_node("%EggCount").text == "0/1",
			"Reset button must restore the jolt count")
		await _key(KEY_SPACE, true)
		_check(not egg.is_cracked, "Standalone jolt must ignore key repeat")
		await _key(KEY_SPACE)
		await _key(KEY_SPACE)
		_check(egg.is_cracked and completions[0] == cycle + 1,
			"Standalone jolt must emit one completion per run")
		_check(scene.get_node("%EggComplete").is_visible_in_tree()
			and scene.get_node("%EggComplete").text == "Edited jolt completion",
			"Standalone completion must preserve scene-authored text")
		_check(scene.animation.is_playing() and scene.animation.current_animation == "crack"
			and not egg.follow_orientation, "A completed jolt must start the crack animation and lock its pose")
	await _key(KEY_R)
	_check(not egg.is_cracked and egg.follow_orientation
		and not scene.animation.is_playing() and not scene.get_node("Contents").visible
		and egg.get_node("ShellLeft").position == Vector3.ZERO
		and egg.get_node("ShellRight").position == Vector3.ZERO,
		"R must restore the closed egg and stop the previous animation")
	scene.apply_motion({"flick": true})
	_check(not egg.is_cracked, "Reset must reject a held or stale jolt")

	egg.required_flicks = 2
	egg.flick_window_seconds = 0.04
	scene.reset_movement()
	await _key(KEY_SPACE)
	_check(egg.flick_count == 1 and not egg.is_cracked
		and scene.get_node("%EggCount").text == "1/2", "Configured two-jolt test must show partial progress")
	await _wait_ms(60)
	_check(egg.flick_count == 0 and scene.get_node("%EggCount").text == "0/2",
		"Standalone partial jolt sequence must expire and update the UI")
	_check(not scene.animation.is_playing() and not scene.get_node("Contents").visible,
		"An incomplete jolt sequence must leave the egg intact")
	egg.required_flicks = 1
	egg.flick_window_seconds = 3.0
	scene.reset_movement()
	var parser := MugicParser.new()
	root.add_child(parser)
	# Tilted resting grip: the vertical axis is shared between X and Z.
	var neutral := PackedFloat32Array([6, 0, 8, 0, 0, 0])
	scene.apply_motion({"flick": false})
	scene.apply_motion({"flick": true, "acc": Vector3(3, 0, 4)})
	_check(not egg.is_cracked, "A flick without a resting acceleration reference must be ignored")
	parser.process_packet(neutral)
	parser.calibrate()
	scene.apply_motion(parser.process_packet(neutral))
	await _wait_ms(270)
	for rejected in [
		[14, 0, 2, 0, 0, 0], # Sideways.
		[9, 0, 12, 0, 0, 0], # Upward.
		[13, 0, -1, 0, 0, 0], # Downward component, mostly sideways.
	]:
		var packet := parser.process_packet(PackedFloat32Array(rejected))
		_check(packet.flick, "Wrong-direction sample must still pass the parser's generic flick threshold")
		scene.apply_motion(packet)
		_check(egg.flick_count == 0 and not egg.is_cracked, "Wrong-direction jolts must leave the egg intact")
		scene.apply_motion(parser.process_packet(neutral))
		await _wait_ms(270)
	scene.apply_motion(parser.process_packet(PackedFloat32Array([3, 0, 4, 0, 0, 0])))
	_check(egg.is_cracked and completions[0] == 4, "A downward jolt must crack the egg from a tilted grip")
	scene.animation.advance(0.5)
	_check(egg.get_node("ShellLeft").position.x < -0.2 and egg.get_node("ShellRight").position.x > 0.2,
		"Crack animation must separate the two shell halves")
	_check(scene.get_node("Contents").visible and scene.get_node("Contents").position.y < 0.85,
		"Crack animation must release and drop the egg contents")
	var animated_rotation: Vector3 = egg.rotation
	scene.apply_motion({"pitch": 80, "yaw": 60, "roll": 40})
	_check(egg.rotation == animated_rotation, "Late sensor orientation must not disturb the crack animation")
	scene.reset_movement()
	scene.animation.advance(2.0)
	_check(not scene.get_node("Contents").visible and not scene.animation.is_playing()
		and egg.get_node("ShellLeft").rotation.is_zero_approx()
		and egg.get_node("ShellRight").position.is_zero_approx(),
		"Restart midway must cancel every old animation track")
	await _key(KEY_SPACE)
	scene.animation.advance(2.0)
	_check(is_equal_approx(scene.get_node("Contents").position.y, 0.075)
		and scene.get_node("Contents").scale.is_equal_approx(Vector3(1.15, 0.4, 1)),
		"Completed animation must settle the white and yolk in the pan")
	_check(completions[0] == 5, "Animation playback and resets must preserve one completion per egg")
	_check(egg.egg_cracked.get_connections().size() == 1
		and egg.flick_progress_changed.get_connections().size() == 1
		and scene.get_node("%ResetButton").pressed.get_connections().size() == 1,
		"Standalone restarts must preserve one callback per scene connection")
	await create_timer(0.2).timeout
	parser.free()
	scene.free()


func _run() -> void:
	var base := MugicMovement.new()
	base.keyboard_enabled = false
	base.cooldown_seconds = 0.03
	root.add_child(base)
	_check(base.handle_action(&"flick"), "First action should be accepted")
	_check(not base.handle_action(&"flick"), "Immediate repeat should hit cooldown")
	# Cooldown uses wall time; a headless SceneTreeTimer can advance on startup delta.
	await _wait_ms(40)
	_check(base.handle_action(&"flick"), "Action should work after cooldown")
	_check(not base.handle_action(&"unrelated"), "Unrelated actions must be ignored")
	base.reset_movement()
	base.movement_enabled = false
	_check(not base.handle_action(&"flick"), "Disabled receiver must ignore actions")
	base.movement_enabled = true
	paused = true
	_check(not base.handle_action(&"flick"), "Paused receiver must ignore actions")
	paused = false
	base.hide()
	_check(not base.handle_action(&"flick"), "Hidden receiver must ignore actions")
	base.free()
	await _test_standalone_mixing()
	await _test_standalone_egg_cracking()

	var main = load("res://scenes/ConnectionManager.tscn").instantiate()
	main.set_script(OfflineConnection)
	root.add_child(main)
	main._on_movement_test_scene_pressed()
	var scene = main.movement_test
	var egg = scene.get_node("Object")
	var completions := [0]
	egg.egg_cracked.connect(func(_data): completions[0] += 1)
	_check(not main.connection_ui.visible, "Opening test must hide connection UI")
	main._on_movement_test_scene_pressed()
	_check(main.movement_test == scene, "Opening test twice must reuse existing scene")
	_check(main.motion_updated.get_connections().size() == 1, "Motion route must connect once")
	await _test_mixing(main, scene)
	# Exercise the two-flick rule independently of Joy's scene's one-flick override.
	egg.required_flicks = 2
	scene.reset_test()
	var downward_flick := {"flick": true, "acc": Vector3(0, 0, 5), "rest_acc": Vector3(0, 0, 10)}

	main.motion_updated.emit({"pitch": 10.0, "yaw": 20.0, "roll": -30.0, "flick": false})
	_check(egg.rotation_degrees.is_equal_approx(Vector3(10, 20, -30)), "Parsed orientation must reach object")
	main.motion_updated.emit(downward_flick)
	main.motion_updated.emit(downward_flick)
	_check(completions[0] == 0 and egg.flick_count == 1, "One or held flick must not crack egg")
	_check(scene.get_node("%EggCount").text == "1/2", "First flick must show progress")
	main.motion_updated.emit({"flick": false})
	main.motion_updated.emit(downward_flick)
	_check(egg.flick_count == 1, "Rapid second flick must hit cooldown")
	await _wait_ms(270)
	main.motion_updated.emit(downward_flick)
	_check(egg.flick_count == 1, "Held spike must not count again after cooldown")
	main.motion_updated.emit({"flick": false})
	main.motion_updated.emit(downward_flick)
	_check(completions[0] == 1 and egg.is_cracked, "Two distinct flicks must crack exactly once")
	_check(scene.get_node("%EggComplete").is_visible_in_tree(), "Completion must update feedback")
	_check(egg.material_override.albedo_color.is_equal_approx(Color(1.0, 0.7, 0.15)), "Completion must change color")
	_check(not egg.crack_egg(), "Direct repeated callback must not duplicate completion")

	await _key(KEY_R)
	_check(not egg.is_cracked, "R must reset the egg")
	main.motion_updated.emit(downward_flick)
	_check(not egg.is_cracked, "Held flick after reset must not crack new egg")
	main.motion_updated.emit({"flick": false})
	main.motion_updated.emit(downward_flick)
	_check(completions[0] == 1 and egg.flick_count == 1, "Reset must require a fresh two-flick sequence")
	await _key(KEY_R)
	_check(egg.flick_count == 0, "Reset must clear partial progress")

	for cycle in range(3):
		scene.get_node("%ResetButton").pressed.emit()
		_check(not egg.is_cracked, "Reset button must clear completion")
		await _key(KEY_SPACE, true)
		_check(not egg.is_cracked, "Keyboard auto-repeat must not crack egg")
		await _key(KEY_SPACE)
		await _key(KEY_SPACE)
		_check(not egg.is_cracked and egg.flick_count == 1, "Keyboard must require two spaced presses")
		await _wait_ms(270)
		await _key(KEY_SPACE)
		await _key(KEY_SPACE)
		_check(completions[0] == 2 + cycle, "Keyboard cycle must complete exactly once")
	_check(main.motion_updated.get_connections().size() == 1, "Restarts must not duplicate motion subscriptions")

	# Shorten only test tuning to check expiration without a slow test suite.
	scene.reset_test()
	egg.flick_window_seconds = 0.04
	await _key(KEY_SPACE)
	await _wait_ms(60)
	_check(egg.flick_count == 0 and not egg.is_cracked, "Partial sequence must expire automatically")
	_check(scene.get_node("%EggCount").text == "0/2", "Expired sequence must clear HUD progress")
	await _wait_ms(250)
	await _key(KEY_SPACE)
	_check(egg.flick_count == 1 and not egg.is_cracked, "Late second flick must start a new sequence")
	egg.flick_window_seconds = 1.5

	# Count is configurable, including restoring one-flick behavior.
	scene.reset_test()
	egg.required_flicks = 3
	egg.cooldown_seconds = 0.0
	await _key(KEY_SPACE)
	await _key(KEY_SPACE)
	_check(not egg.is_cracked, "Three-flick configuration must reject completion after two")
	await _key(KEY_SPACE)
	_check(egg.is_cracked and completions[0] == 5, "Three-flick configuration must complete on third")
	scene.reset_test()
	egg.required_flicks = 1
	await _key(KEY_SPACE)
	_check(egg.is_cracked and completions[0] == 6, "One-flick configuration must remain available")
	egg.required_flicks = 2
	egg.cooldown_seconds = 0.25

	# Feed real parser output into the same production signal route.
	scene.reset_test()
	var neutral := PackedFloat32Array([0, 0, 10, 0, 0, 0])
	var downward := PackedFloat32Array([0, 0, 5, 0, 0, 0])
	main.mugic.process_packet(neutral)
	main.mugic.calibrate()
	main.motion_updated.emit(main.mugic.process_packet(neutral))
	await _wait_ms(270)
	main.motion_updated.emit(main.mugic.process_packet(downward))
	_check(not egg.is_cracked and egg.flick_count == 1, "One downward jolt must start the two-jolt sequence")
	main.motion_updated.emit(main.mugic.process_packet(neutral))
	await _wait_ms(270)
	main.motion_updated.emit(main.mugic.process_packet(downward))
	_check(egg.is_cracked and completions[0] == 7, "Two parsed downward jolts must trigger the egg callback")
	# Let the parser's delayed flick_direction callback finish before freeing it.
	await create_timer(0.2).timeout
	main.free()
	print("Movement tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
