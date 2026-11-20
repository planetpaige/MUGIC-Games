extends Node3D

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

func open_settings():
	var settings = settings_menu.instantiate()
	$MainMenu.hide()
	add_child(settings)
	settings.settings_closed.connect(unclose_overlay)

func open_main_menu():
	pass

func open_level_select():
	pass

# Close the game
func quit_app():
	get_tree().quit()

func unclose_overlay():
	$MainMenu.show()
