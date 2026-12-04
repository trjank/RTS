class_name SingleplayerSaveFile extends HBoxContainer

signal request_load
signal request_save

# If empty, bring to create battle menu
# If nonempty, jump into battle and load it

static func create() -> SingleplayerSaveFile:
	return preload("res://main_menu/singleplayer_submenu/singleplayer_save_file.tscn").instantiate()

func _on_load_save_pressed() -> void:
	request_load.emit()
	Globals.main.state = Main.State.SINGLEPLAYER

func _on_delete_save_pressed() -> void:
	request_save.emit()
