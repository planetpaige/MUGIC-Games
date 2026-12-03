extends Node3D
## Standalone version of Joy's jolt interaction.
## Forward parsed packets to apply_motion() and listen for egg_cracked.

signal egg_cracked(data: Dictionary)

@onready var egg: EggCrackingMovement = $Object
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var _follow_orientation := egg.follow_orientation


func _ready() -> void:
	reset_movement()


func apply_motion(data: Dictionary) -> void:
	egg.apply_motion(data)


func reset_movement() -> void:
	animation.stop()
	animation.play(&"RESET")
	animation.advance(0.0)
	animation.stop()
	egg.follow_orientation = _follow_orientation
	egg.reset_movement()


func _on_flick_progress_changed(count: int, required: int) -> void:
	%EggCount.text = "%d/%d" % [count, required]
	%EggWindow.text = "%.1f" % egg.flick_window_seconds
	_update_feedback()


func _on_egg_cracked(data: Dictionary) -> void:
	_update_feedback()
	_follow_orientation = egg.follow_orientation
	egg.follow_orientation = false
	animation.play(&"crack")
	egg_cracked.emit(data)


func _update_feedback() -> void:
	%EggActive.visible = not egg.is_cracked
	%EggComplete.visible = egg.is_cracked


func _unhandled_key_input(event: InputEvent) -> void:
	if egg.keyboard_enabled and egg.is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R or event.keycode == KEY_R:
			reset_movement()
			get_viewport().set_input_as_handled()
