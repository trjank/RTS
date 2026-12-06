class_name GamemodeButton extends Button

var gamemode: Gamemode:
	set = set_gamemode

static func create() -> GamemodeButton:
	return preload("res://battle/gamemode/gamemode_button.tscn").instantiate()

func set_gamemode(new_gamemode: Gamemode) -> void:
	gamemode = new_gamemode
	text = gamemode.display_name if gamemode != null else "<none>"
