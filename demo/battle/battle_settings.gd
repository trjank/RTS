class_name BattleSettings extends VBoxContainer

signal request_create_game

@export var battle: Battle:
	set = set_battle
@export var editable := true:
	set = set_editable

func set_battle(new_battle: Battle) -> void:
	battle = new_battle
	editable = new_battle != null
	sync()

func set_editable(is_editable: bool) -> void:
	editable = is_editable
	_toggle_input()

func _toggle_input() -> void:
	if not is_node_ready():
		return

func sync() -> void:
	pass

func save() -> void:
	sync()

func _on_create_game_button_pressed() -> void:
	request_create_game.emit()
