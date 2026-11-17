extends PanelContainer


func _on_play_button_pressed() -> void:
	globals.connection_menu_opened.emit()

func _on_settings_button_pressed() -> void:
	globals.settings_opened.emit()

func _on_quit_pressed() -> void:
	globals.app_quit.emit()
