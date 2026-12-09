class_name BattleSettings extends VBoxContainer

@export var battle: Battle:
	set = set_battle
@export var editable := true:
	set = set_editable
@export var friendly_fire_check_box: CheckBox
@export var fair_resources_check_box: CheckBox
@export var retrofits_check_box: CheckBox
@export var tech_tree_check_box: CheckBox
@export var map_selector: MapSelector

func _ready() -> void:
	update_edit_input()
	sync()

func set_editable(is_editable: bool) -> void:
	editable = is_editable
	update_edit_input()

func set_battle(new_battle: Battle) -> void:
	if battle != null:
		_disconnect_signals(battle)
	if new_battle != null:
		_connect_signals(new_battle)
	battle = new_battle
	update_edit_input()
	sync()

func update_edit_input() -> void:
	if not is_node_ready():
		return
	var disabled := battle == null or not editable
	friendly_fire_check_box.disabled = disabled
	fair_resources_check_box.disabled = disabled
	retrofits_check_box.disabled = disabled
	tech_tree_check_box.disabled = disabled

func sync() -> void:
	if not is_node_ready():
		return
	if battle == null:
		_clear_ui()
	else:
		_set_ui()

func _set_ui() -> void:
	map_selector.map = battle.map
	friendly_fire_check_box.button_pressed = battle.friendly_fire_enabled
	fair_resources_check_box.button_pressed = battle.fair_resource_distribution
	retrofits_check_box.button_pressed = battle.retrofits_enabled
	tech_tree_check_box.button_pressed = battle.tech_tree_enabled

func _clear_ui() -> void:
	map_selector.map = null
	friendly_fire_check_box.button_pressed = false
	fair_resources_check_box.button_pressed = false
	retrofits_check_box.button_pressed = false
	tech_tree_check_box.button_pressed = false

func _connect_signals(new_battle: Battle) -> void:
	return
	new_battle.map_changed.connect(sync)

func _disconnect_signals(old_battle: Battle) -> void:
	return
	old_battle.map_changed.disconnect(sync)

func _on_friendly_fire_check_box_toggled(toggled_on: bool) -> void:
	battle.friendly_fire_enabled = toggled_on
	friendly_fire_check_box.button_pressed = battle.friendly_fire_enabled

func _on_fair_resource_distribution_check_box_toggled(toggled_on: bool) -> void:
	battle.fair_resource_distribution = toggled_on
	fair_resources_check_box.button_pressed = battle.fair_resource_distribution

func _on_retrofits_check_box_toggled(toggled_on: bool) -> void:
	battle.retrofits_enabled = toggled_on
	retrofits_check_box.button_pressed = battle.retrofits_enabled

func _on_tech_tree_check_box_toggled(toggled_on: bool) -> void:
	battle.tech_tree_enabled = toggled_on
	tech_tree_check_box.button_pressed = battle.tech_tree_enabled

func _on_map_selector_map_changed(new_map: Map) -> void:
	battle.map = new_map
	map_selector.map = battle.map
