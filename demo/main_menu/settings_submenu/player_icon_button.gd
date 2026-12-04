class_name PlayerIconButton extends Button

var player_icon := Player.Icon.NONE:
	set = set_player_icon

static func create() -> PlayerIconButton:
	return preload("res://main_menu/settings_submenu/player_icon_button.tscn").instantiate()

func _ready() -> void:
	icon = Player.ICONS[player_icon]

func set_player_icon(new_player_icon: Player.Icon) -> void:
	player_icon = new_player_icon
	icon = Player.ICONS[player_icon]
