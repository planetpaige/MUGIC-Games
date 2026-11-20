extends PanelContainer

# emitted when Play or something is pressed
signal connection_menu_opened

# emitted when Setting button is pressed
signal settings_opened

# emitted when closing the app
signal app_quit

func _on_play_button_pressed() -> void:
	connection_menu_opened.emit()

func _on_settings_button_pressed() -> void:
	settings_opened.emit()

func _on_quit_pressed() -> void:
	app_quit.emit()
