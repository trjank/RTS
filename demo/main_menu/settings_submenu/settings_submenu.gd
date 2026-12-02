extends PanelContainer

signal back_button_pressed

@export var reset_button: Button
@export var volume_value: Label
@export var music_volume_value: Label
@export var volume_slider: HSlider
@export var music_volume_slider: HSlider
@export var name_input: LineEdit
@export var clan_input: LineEdit
@export var color_picker: ColorPicker

func _on_back_button_pressed() -> void:
	back_button_pressed.emit()

func _ready() -> void:
	volume_slider.value = Globals.volume
	music_volume_slider.value = Globals.music_volume
	name_input.text = Account.me.name
	clan_input.text = Account.me.clan
	color_picker.color = Account.me.color

func _on_volume_slider_value_changed(value: float) -> void:
	Globals.volume = value
	volume_value.text = "%.0f" % value

func _on_music_volume_slider_value_changed(value: float) -> void:
	Globals.music_volume = value
	music_volume_value.text = "%.0f" % value

func _on_reset_button_pressed() -> void:
	InputMap.load_from_project_settings()
	Keybind.load_from_input_map()
	Keybind.notify_input_map_changed()

func _on_name_edit_text_changed(new_text: String) -> void:
	Account.me.name = new_text

func _on_clan_edit_text_changed(new_text: String) -> void:
	Account.me.clan = new_text

func _on_color_picker_color_changed(color: Color) -> void:
	Account.me.color = color
