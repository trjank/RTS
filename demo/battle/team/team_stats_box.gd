class_name TeamStatsBox extends PanelContainer

const MIN_LIGHTNESS := 0.5
const MAX_LIGHTNESS := 1.0

@export var team_name_label: Label
@export var celestials_owned_counter: Label
@export var units_killed_counter: Label
@export var units_lost_counter: Label
@export var value_gain_counter: ResourceCounter

var team: Team:
	set = set_team

static func create() -> TeamStatsBox:
	return preload("res://battle/team/team_stats_box.tscn").instantiate()

static func _fix_contrast(color: Color) -> Color:
	color.ok_hsl_l = clampf(color.ok_hsl_l, MIN_LIGHTNESS, MAX_LIGHTNESS)
	return color

func _ready() -> void:
	update_ui()

func set_team(new_team: Team) -> void:
	if team != null:
		team.stats_changed.disconnect(update_ui)
	if new_team != null:
		new_team.stats_changed.connect(update_ui)
	team = new_team
	update_ui()

func update_ui() -> void:
	if not is_node_ready():
		return
	if team == null:
		_clear_ui()
	else:
		_set_ui()

func _clear_ui() -> void:
	team_name_label.modulate = _fix_contrast(Color.WHITE)
	team_name_label.text = ""
	celestials_owned_counter.text = "0"
	units_killed_counter.text = "0"
	units_lost_counter.text = "0"
	value_gain_counter.resources = StrategicResources.NONE

func _set_ui() -> void:
	team_name_label.modulate = _fix_contrast(team.color)
	team_name_label.text = team.display_name
	celestials_owned_counter.text = "%d" % team.celestials_owned
	units_killed_counter.text = "%d" % team.units_killed
	units_lost_counter.text = "%d" % team.units_lost
	value_gain_counter.resources = team.calculate_value_gain()
