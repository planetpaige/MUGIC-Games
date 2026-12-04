extends Control

signal screen_closed
signal new_room_requested
signal join_room_screen_opened

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_back_pressed() -> void:
	screen_closed.emit("LobbyConnectScreen")


func _on_create_button_pressed() -> void:
	new_room_requested.emit()
	# Doesn't have a signal for opening waiting room since i'll have multiplayer spawner spawn it


func _on_join_button_pressed() -> void:
	join_room_screen_opened.emit()
