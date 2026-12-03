extends Node3D

var screen_stack = ["MainMenu"]

# Screens/overlays that can be brought up
@export var settings_menu : PackedScene
@export var lobby_connect_screen : PackedScene

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print(NetworkManager.get_local_ip())
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

# Signal handlers to open screens and overlays
func open_mugic_connection():
	pass

func open_settings():
	var settings = settings_menu.instantiate()
	add_child(settings)
	if screen_stack.back() == "MainMenu":
		$MainMenu.hide()
	screen_stack.push_back("SettingsMenu")
	# Connect signal
	settings.screen_closed.connect(close_screen)

func open_main_menu():
	pass

func open_singlemultiplayer_select():
	pass

func open_lobby_connect():
	var lobby_connect = lobby_connect_screen.instantiate()
	add_child(lobby_connect)
	screen_stack.push_back("LobbyConnectScreen")
	lobby_connect.screen_closed.connect(close_screen)

func open_level_select():
	pass

# Close the game
func quit_app():
	get_tree().quit()

# handles signals "settings_closed", and any other closing overlays
func close_screen(caller : String):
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
		print("Error: Screen being closed does not match top of stack. " + 
		caller + " is trying to close, but top of stack is " + screen_stack.back())
