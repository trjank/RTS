class_name BattleSettings extends VBoxContainer

@export var battle: Battle:
	set = set_battle
@export var editable := true:
	set = set_editable
@export var friendly_fire_check_box: CheckBox
@export var fair_resources_check_box: CheckBox
@export var retrofits_check_box: CheckBox
@export var tech_tree_check_box: CheckBox

func _ready() -> void:
	sync()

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
	var disabled := not editable
	friendly_fire_check_box.disabled = disabled
	fair_resources_check_box.disabled = disabled
	retrofits_check_box.disabled = disabled
	tech_tree_check_box.disabled = disabled

func sync() -> void:
	if battle == null:
		return
	friendly_fire_check_box.button_pressed = battle.friendly_fire_enabled
	fair_resources_check_box.button_pressed = battle.fair_resource_distribution
	retrofits_check_box.button_pressed = battle.retrofits_enabled
	tech_tree_check_box.button_pressed = battle.tech_tree_enabled

func save() -> void:
	if battle == null:
		return
	battle.friendly_fire_enabled = friendly_fire_check_box.button_pressed
	battle.fair_resource_distribution = fair_resources_check_box.button_pressed
	battle.retrofits_enabled = retrofits_check_box.button_pressed
	battle.tech_tree_enabled = tech_tree_check_box.button_pressed
	sync()

func _on_friendly_fire_check_box_toggled(_toggled_on: bool) -> void:
	save() # Update all settings

func _on_fair_resource_distribution_check_box_toggled(_toggled_on: bool) -> void:
	save() # Update all settings

func _on_retrofits_check_box_toggled(_toggled_on: bool) -> void:
	save() # Update all settings

func _on_tech_tree_check_box_toggled(_toggled_on: bool) -> void:
	save() # Update all settings
