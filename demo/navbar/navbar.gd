extends PanelContainer

func _on_design_button_pressed() -> void:
	Globals.main.state = Main.State.DESIGN

func _on_menu_button_pressed() -> void:
	Globals.main.state = Main.State.MAIN_MENU

func _on_ships_button_pressed():
	Globals.main.state = Main.State.FLEET

func _on_singleplayer_button_pressed() -> void:
	Globals.main.state = Main.State.SINGLEPLAYER

func _on_multiplayer_button_pressed() -> void:
	Globals.main.state = Main.State.MULTIPLAYER
