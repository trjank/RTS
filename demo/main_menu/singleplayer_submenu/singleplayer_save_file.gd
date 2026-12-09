class_name SingleplayerSaveFile extends HBoxContainer

signal request_load
signal request_save

var slot := 1
var is_empty := true
var timestamp := ""

static func create() -> SingleplayerSaveFile:
	return preload("res://main_menu/singleplayer_submenu/singleplayer_save_file.tscn").instantiate()

func _on_load_save_pressed() -> void:
	request_load.emit()
	Globals.main.state = Main.State.SINGLEPLAYER
	Globals.main.get_singleplayer_battle().lobby.visible = true

func _on_delete_save_pressed() -> void:
	request_save.emit()
