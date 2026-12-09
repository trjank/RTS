class_name TeamSettings extends VBoxContainer

signal request_join_team(team: Team)
signal request_add_bot(team: Team)

@export var battle: Battle:
	set = set_battle
@export var show_default_team := true:
	set = set_show_default_team

var _team_boxes: Dictionary[Team, TeamBox] = {}

static func create() -> TeamSettings:
	return preload("res://battle/team/team_settings.tscn").instantiate()

func get_team_box(team: Team) -> TeamBox:
	return _team_boxes.get(team)

func set_show_default_team(show_default: bool) -> void:
	if battle != null and battle.get_default_team() in _team_boxes:
		_team_boxes[battle.get_default_team() ].visible = show_default
	show_default_team = show_default

func set_battle(new_battle: Battle) -> void:
	if new_battle == battle:
		return
	if battle != null:
		_disconnect_signals(battle)
	if new_battle != null:
		_connect_signals(new_battle)
	battle = new_battle
	update_teams()

func add_team(team: Team) -> bool:
	if team == null or team in _team_boxes:
		return false
	var team_box := TeamBox.create()
	team_box.team = team
	team_box.request_join_team.connect(request_join_team.emit)
	team_box.request_add_bot.connect(request_add_bot.emit)
	team_box.visible = show_default_team or battle == null or team != battle.get_default_team()
	_team_boxes[team] = team_box
	add_child(team_box)
	return true

func remove_team(team: Team) -> bool:
	if not team in _team_boxes:
		return false
	_team_boxes[team].queue_free()
	_team_boxes.erase(team)
	return true

func clear() -> void:
	for team in _team_boxes:
		_team_boxes[team].queue_free()
	_team_boxes.clear()

func update_teams() -> void:
	clear()
	var added := battle.get_teams().map(add_team) if battle != null else []
	assert(not added.has(false) )

func _disconnect_signals(old_battle: Battle) -> void:
	request_join_team.disconnect(old_battle.join_team)
	request_add_bot.disconnect(old_battle.add_bot)
	old_battle.team_created.disconnect(add_team)
	old_battle.team_removed.disconnect(remove_team)
	old_battle.cleared_teams.disconnect(update_teams)

func _connect_signals(new_battle: Battle) -> void:
	request_join_team.connect(new_battle.join_team)
	request_add_bot.connect(new_battle.add_bot)
	new_battle.team_created.connect(add_team)
	new_battle.team_removed.connect(remove_team)
	new_battle.cleared_teams.connect(update_teams)
