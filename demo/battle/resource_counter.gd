class_name ResourceCounter extends GridContainer

@export var show_zeros := true:
	set = set_show_zeros
@export var show_time := false:
	set = set_show_time
@export var alloy_label: Label
@export var crystals_label: Label
@export var science_label: Label
@export var time_label: Label
@export var alloy_icon: TextureRect
@export var crystals_icon: TextureRect
@export var science_icon: TextureRect
@export var time_icon: TextureRect

## NOTE: You must call update_ui() manually
var resources := StrategicResources.NONE:
	set = set_resources
var time_sec := 0:
	set = set_time_sec

func _ready() -> void:
	update_ui()

func set_show_zeros(is_enabled: bool) -> void:
	show_zeros = is_enabled
	update_visibility()

func set_show_time(is_enabled: bool) -> void:
	show_time = is_enabled
	update_visibility()

func set_time_sec(new_time_sec: int) -> void:
	time_sec = new_time_sec
	update_ui()

func set_resources(new_resources: StrategicResources) -> void:
	resources = new_resources if new_resources != null else StrategicResources.NONE
	update_ui()

func update_ui() -> void:
	if not is_node_ready():
		return
	time_label.text = "%dm %02ds" % [time_sec / 60, time_sec % 60]
	alloy_label.text = StrategicResources.to_str(resources.alloy)
	crystals_label.text = StrategicResources.to_str(resources.crystals)
	science_label.text = StrategicResources.to_str(resources.science)
	update_visibility()

func update_visibility() -> void:
	if not is_node_ready():
		return
	_toggle_time(show_time and (show_zeros or time_sec != 0) )
	_toggle_alloy(show_zeros or not is_zero_approx(resources.alloy) )
	_toggle_crystals(show_zeros or not is_zero_approx(resources.crystals) )
	_toggle_science(show_zeros or not is_zero_approx(resources.science) )

func _toggle_alloy(alloy_visible: bool) -> void:
	alloy_label.visible = alloy_visible
	alloy_icon.visible = alloy_visible

func _toggle_crystals(crystals_visible: bool) -> void:
	crystals_label.visible = crystals_visible
	crystals_icon.visible = crystals_visible

func _toggle_science(science_visible: bool) -> void:
	science_label.visible = science_visible
	science_icon.visible = science_visible

func _toggle_time(time_visible: bool) -> void:
	time_label.visible = time_visible
	time_icon.visible = time_visible
