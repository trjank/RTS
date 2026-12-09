class_name TeamBox extends VBoxContainer

signal request_join_team(this_team: Team)
signal request_add_bot(this_team: Team)

const MIN_LIGHTNESS := 0.5
const MAX_LIGHTNESS := 1.0

@export var players_container: VBoxContainer
@export var team_name_label: Label
@export var join_button: Button
@export var add_bot_button: Button

var team: Team:
	set = set_team

var _player_boxes: Dictionary[Player, PlayerBox] = {}

static func create() -> TeamBox:
	return preload("res://battle/team/team_box.tscn").instantiate()

static func _fix_contrast(color: Color) -> Color:
	color.ok_hsl_l = clampf(color.ok_hsl_l, MIN_LIGHTNESS, MAX_LIGHTNESS)
	return color

func _ready() -> void:
	update_ui()

func get_player_box(player: Player) -> PlayerBox:
	return _player_boxes.get(player)

func set_team(new_team: Team) -> void:
	if team != null:
		_disconnect_signals(team)
	if new_team != null:
		_connect_signals(new_team)
	team = new_team
	update_players()
	update_ui()

func add_player(player: Player) -> bool:
	if player in _player_boxes:
		return false
	var player_box := PlayerBox.create()
	player_box.player = player
	_player_boxes[player] = player_box
	players_container.add_child(player_box)
	update_ui()
	return true

func remove_player(player: Player) -> bool:
	if not player in _player_boxes:
		return false
	_player_boxes[player].queue_free()
	_player_boxes.erase(player)
	update_ui()
	return true

func update_players() -> void:
	clear_players()
	var added := team._players.map(add_player) if team != null else []
	assert(not added.has(false) )

func clear_players() -> void:
	for player in _player_boxes:
		_player_boxes[player].queue_free()
	_player_boxes.clear()

func update_ui() -> void:
	if not is_node_ready():
		return
	if team == null:
		_clear_ui()
	else:
		_set_ui()

func _set_ui() -> void:
	join_button.visible = not team.contains_me()
	add_bot_button.visible = not team.is_full()
	team_name_label.text = team.display_name
	team_name_label.modulate = _fix_contrast(team.color)

func _clear_ui() -> void:
	join_button.visible = false
	add_bot_button.visible = false
	team_name_label.text = ""
	team_name_label.modulate = _fix_contrast(Color.WHITE)

func _disconnect_signals(old_team: Team) -> void:
	old_team.display_name_changed.disconnect(_update_name)
	old_team.player_joined.disconnect(add_player)
	old_team.player_left.disconnect(remove_player)

func _connect_signals(new_team: Team) -> void:
	new_team.display_name_changed.connect(_update_name)
	new_team.player_joined.connect(add_player)
	new_team.player_left.connect(remove_player)

func _update_name(_old_name: String, new_name: String) -> void:
	team_name_label.text = new_name

func _on_join_button_pressed() -> void:
	request_join_team.emit(team)

func _on_add_bot_button_pressed() -> void:
	request_add_bot.emit(team)
