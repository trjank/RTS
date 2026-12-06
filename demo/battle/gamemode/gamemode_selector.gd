class_name GamemodeSelector extends HFlowContainer

signal gamemode_selected(gamemode: Gamemode)

var mode: Gamemode:
	set = set_gamemode

var _button_group := ButtonGroup.new()
var _buttons: Dictionary[Gamemode, GamemodeButton] = {}

func _ready() -> void:
	_button_group.pressed.connect(_on_button_pressed)

func get_button(gamemode: Gamemode) -> GamemodeButton:
	return _buttons.get(gamemode)

func set_gamemode(new_mode: Gamemode) -> void:
	if new_mode == mode:
		return
	if new_mode in _buttons:
		_buttons[new_mode].button_pressed = true
	mode = new_mode
	gamemode_selected.emit(new_mode)

func clear() -> void:
	for gamemode in _buttons:
		_buttons[gamemode].queue_free()
	_buttons.clear()

func add_gamemode(gamemode: Gamemode) -> bool:
	if gamemode == null or gamemode in _buttons:
		return false
	var button := GamemodeButton.create()
	button.gamemode = gamemode
	button.button_group = _button_group
	button.button_pressed = gamemode == mode
	add_child(button)
	_buttons[gamemode] = button
	return true

func add_gamemodes(gamemodes: Array[Gamemode] ) -> void:
	var added := gamemodes.map(add_gamemode)
	assert(not added.has(false) )

func remove_gamemode(gamemode: Gamemode) -> bool:
	if not gamemode in _buttons:
		return false
	_buttons[gamemode].queue_free()
	return _buttons.erase(gamemode)

func _on_button_pressed(button: GamemodeButton) -> void:
	mode = button.gamemode
