extends Node3D

var screen_stack = ["MainMenu"]

# Menus that can be brought up
@export var settings_menu : PackedScene


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func open_connection_menu():
	pass

# handles signal "settings_opened"
func open_settings():
	print("Settings opened")
	var settings = settings_menu.instantiate()
	add_child(settings)
	if screen_stack.back() == "MainMenu":
		$MainMenu.hide()
	screen_stack.push_back("SettingsMenu")
	# Connect settings_closed signal
	settings.settings_closed.connect(close_overlay)

func open_main_menu():
	pass

func open_level_select():
	pass

# Close the game
func quit_app():
	get_tree().quit()

# handles signals "settings_closed", and any other closing overlays
func close_overlay(caller : String):
	if screen_stack.back() == caller:
		var calling_node = get_node(caller)
		# Close the overlay
		if calling_node: 
			calling_node.queue_free()
		screen_stack.pop_back()
		# Show the screen under it
		if screen_stack.back() and get_node(screen_stack.back()):
			get_node(screen_stack.back()).show()
	else:
		print("Error: Overlay being closed does not match top of stack.")
