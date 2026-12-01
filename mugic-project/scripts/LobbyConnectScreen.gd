extends Control

signal screen_closed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_back_pressed() -> void:
	screen_closed.emit("LobbyConnectScreen")


func _on_create_button_pressed() -> void:
	# open the HostScreen scene
	pass # Replace with function body.


func _on_join_button_pressed() -> void:
	# open the Enter
	pass # Replace with function body.
