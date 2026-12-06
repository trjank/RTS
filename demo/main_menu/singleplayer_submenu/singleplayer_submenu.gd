extends PanelContainer

signal back_button_pressed

@export var saves_container: VBoxContainer

func _ready() -> void:
	for i in range(Globals.NUM_SINGLEPLAYER_SAVES):
		saves_container.add_child(SingleplayerSaveFile.create() )

func _on_back_button_pressed() -> void:
	back_button_pressed.emit()
