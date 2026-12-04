extends HFlowContainer

var button_group := ButtonGroup.new()

var _buttons: Dictionary[Player.Icon, PlayerIconButton] = {}

func _ready() -> void:
	for icon in Player.Icon.values():
		add_icon(icon)
	select_icon(Account.me.icon)
	Account.me.icon_changed.connect(select_icon)
	button_group.pressed.connect(_on_button_pressed)

func _on_button_pressed(button: PlayerIconButton) -> void:
	Account.me.icon = button.player_icon

func select_icon(icon: Player.Icon) -> void:
	if icon in _buttons:
		_buttons[icon].button_pressed = true
	elif button_group.get_pressed_button() != null:
		button_group.get_pressed_button().button_pressed = false

func add_icon(icon: Player.Icon) -> void:
	if icon in _buttons:
		return
	var button := PlayerIconButton.create()
	button.player_icon = icon
	button.button_group = button_group
	_buttons[icon] = button
	add_child(button)
