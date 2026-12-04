extends Node3D

var screen_stack = ["MainMenu"] ## Stack screen names should match their scene name. Should be String and not enum since the scenes themselves send the signal with their name

# Screens/overlays that can be brought up
@export var main_menu : PackedScene
@export var settings_menu : PackedScene
@export var lobby_connect_screen : PackedScene
@export var waiting_room_screen: PackedScene
@export var level_selection_screen : PackedScene
@export var join_room_screen : PackedScene

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	open_lobby_connect()
	$MainMenu.hide()
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

# Signal handler for opening screens and overlays

func open_mugic_connection():
	pass

## Opens the settings menu and connects its signals
func open_settings():
	var settings = settings_menu.instantiate()
	add_child(settings)
	if screen_stack.back() == "MainMenu":
		$MainMenu.hide()
	screen_stack.push_back("SettingsMenu")
	# Connect signals
	settings.screen_closed.connect(close_screen)

## Opens the settings menu and connects its signals
func open_main_menu():
	var menu = main_menu.instantiate()
	add_child(menu)
	screen_stack.push_back("MainMenu")
	# Connect signals
	menu.app_quit.connect(quit_app)
	menu.connection_menu_opened.connect(open_mugic_connection)
	menu.settings_opened.connect(open_settings)

## Opens the settings menu and connects its signals
func open_singlemultiplayer_select():
	pass

## Opens the Create vs. Join a room screen
func open_lobby_connect():
	var lobby_connect = lobby_connect_screen.instantiate()
	add_child(lobby_connect)
	# hide previous screen
	var prev = get_node(screen_stack.back())
	if prev: 
		prev.hide()
	screen_stack.push_back("LobbyConnectScreen")
	# connect signals
	lobby_connect.screen_closed.connect(close_screen)
	#lobby_connect.waiting_room_screen_opened.connect(open_waiting_room)
	lobby_connect.join_room_screen_opened.connect(open_join_room)
	lobby_connect.new_room_requested.connect(create_new_room)

## Opens the room 
func open_waiting_room():
	var waiting_room = waiting_room_screen.instantiate()
	add_child(waiting_room)
	waiting_room.name = "WaitingRoom"
	# hide previous screen
	var prev = get_node(screen_stack.back())
	if prev: 
		prev.hide()	
	screen_stack.push_back("WaitingRoom")
	# connect signals
	waiting_room.screen_closed.connect(close_screen)
	waiting_room.role_select_screen_opened.connect(open_role_select)

## Called when player presses "Create a room" in LobbyConnectScreen
func create_new_room():
	var code = $NetworkManager.create_room()
	# Spawn in the waiting room via MultiplayerSpawner
	open_waiting_room()
	$WaitingRoom.set_join_code(code)

func open_join_room():
	var join_room = join_room_screen.instantiate()
	add_child(join_room)
	# hide previous screen
	var prev = get_node(screen_stack.back())
	if prev: 
		prev.hide()	
	screen_stack.push_back("JoinRoomScreen")
	# Connect signals
	join_room.screen_closed.connect(close_screen)
	join_room.join_attempted.connect(connect_to_room) # TODO
	
	$NetworkManager.set_up_listening()

## Specifically for client. Called when player enters a code and presses Enter
func connect_to_room(code):
	var result = $NetworkManager.join_room(code)
	if result == OK:
		$NetworkManager.clean_up_listen()
		print("Successful connection")
		$JoinRoomScreen.hide()
		# debug
		#$WaitingRoom.test_connection.rpc()
		print("two")
		#$WaitingRoom.enable_proceed.rpc()
		#$WaitingRoom.update_player_2_info.rpc()
		#$WaitingRoom.test_connection.rpc()
		#$WaitingRoom.test_connection.rpc()

## Specifically for server
func _upon_player_connect():
	print("Successful Connection")
	$NetworkManager.clean_up_broadcast()
	print("one")
	$WaitingRoom.enable_proceed.rpc()
	$WaitingRoom.update_player_2_info.rpc()

func open_role_select():
	#var role_select = role_select_screen.instantiate()
	#add_child(role_select)
	#screen_stack.push_back("RoleSelect") # make sure this is right
	#role_select.screen_closed.connect(close_screen)
	pass

func open_level_select():
	var level_select = level_selection_screen.instantiate()
	add_child(level_select)
	screen_stack.push_back("LevelSelection")
	# TODO: add a screen_closed signal to level select screen
	level_select.screen_closed.connect(close_screen)

# Close the game
func quit_app():
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("player_move_forward"):
		$WaitingRoom.test_connection.rpc()

# Handles signals "screen_closed", and any other closing overlays. Usually connected to "Back" buttons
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
