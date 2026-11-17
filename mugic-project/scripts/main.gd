extends Node3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Connect relevant signals
	globals.connection_level_opened.connect(open_connection_menu)
	globals.settings_opened.connect(open_settings)
	globals.main_menu_opened.connect(open_main_menu)
	globals.level_select_opened.connect(open_level_select)
	globals.app_quit.connect(quit_app)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func open_connection_menu():
	pass

func open_settings():
	pass

func open_main_menu():
	pass

func open_level_select():
	pass

# Close the game
func quit_app():
	get_tree().quit()
