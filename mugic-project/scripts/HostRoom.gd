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
	screen_closed.emit("HostRoom")

func _on_proceed_pressed() -> void:
	role_select_screen_opened.emit()

func update_join_code(code: String):
	$MarginContainer/VBoxContainer/JoinCode.text = code
