class_name TeamStats extends VBoxContainer

@export var battle: Battle:
	set = set_battle
@export var show_default_team := false:
	set = set_show_default_team

var _team_stat_boxes: Dictionary[Team, TeamStatsBox] = {}

func get_team_stats_box(team: Team) -> TeamStatsBox:
	return _team_stat_boxes.get(team)

func set_show_default_team(show_default: bool) -> void:
	if battle != null and battle.get_default_team() in _team_stat_boxes:
		_team_stat_boxes[battle.get_default_team() ].visible = show_default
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
	if team == null or team in _team_stat_boxes:
		return false
	var team_box := TeamStatsBox.create()
	team_box.team = team
	team_box.visible = show_default_team or battle == null or team != battle.get_default_team()
	_team_stat_boxes[team] = team_box
	add_child(team_box)
	return true

func remove_team(team: Team) -> bool:
	if not team in _team_stat_boxes:
		return false
	_team_stat_boxes[team].queue_free()
	return _team_stat_boxes.erase(team)

func clear() -> void:
	for team in _team_stat_boxes:
		_team_stat_boxes[team].queue_free()
	_team_stat_boxes.clear()

func update_teams() -> void:
	clear()
	var added := battle.get_teams().map(add_team) if battle != null else []
	assert(not added.has(false) )

func _disconnect_signals(old_battle: Battle) -> void:
	old_battle.team_created.disconnect(add_team)
	old_battle.team_removed.disconnect(remove_team)
	old_battle.cleared_teams.disconnect(update_teams)

func _connect_signals(new_battle: Battle) -> void:
	new_battle.team_created.connect(add_team)
	new_battle.team_removed.connect(remove_team)
	new_battle.cleared_teams.connect(update_teams)
