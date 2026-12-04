extends MarginContainer

signal screen_closed
signal role_select_screen_opened

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_back_pressed() -> void:
	screen_closed.emit("WaitingRoom")

@rpc("call_local")
func _on_proceed_pressed() -> void:
	# DEBUG TODO
	print("Proceed pressed, emitting role_select_screen_opened")
	role_select_screen_opened.emit()

func set_join_code(code: String):
	$MarginContainer/VBoxContainer/JoinCode.text = code

@rpc("any_peer", "call_local")
func update_join_code(code: String):
	$MarginContainer/VBoxContainer/JoinCode.text = code

@rpc("any_peer", "call_local")
func disable_proceed():
	$MarginContainer2/Proceed.disabled = true

@rpc("any_peer", "call_local")
func enable_proceed():
	$MarginContainer2/Proceed.disabled = false

@rpc("any_peer","call_local")
func update_player_2_info():
	# TODO: make it actually accurate
	$MarginContainer/VBoxContainer/Hbox/Panel2/PlayerTwoLabel.text = "Player 2: \nConnected\nController status: Not Found"

@rpc("any_peer","call_local")
func test_connection():
	print("AAAAAAAAAAAAAAAA")
	
