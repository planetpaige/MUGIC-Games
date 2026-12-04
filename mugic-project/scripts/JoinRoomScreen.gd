extends MarginContainer

signal screen_closed
signal join_attempted

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_back_pressed() -> void:
	screen_closed.emit("LobbyConnectScreen")

func _on_code_entered() -> void:
	join_attempted.emit($VBoxContainer/VBoxContainer/CodeEntryBox.text)
