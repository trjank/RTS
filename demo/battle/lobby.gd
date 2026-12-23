class_name Lobby extends PanelContainer

const DEFAULT_NAME := "Lobby"

@export var battle: Battle:
	set = set_battle
@export var battle_settings: BattleSettings
@export var team_settings: TeamSettings
@export var team_stats: TeamStats
@export var chat_box: ChatBox
@export var gamemode_selector: GamemodeSelector
@export var name_label: Label
@export var start_button: Button

func _ready() -> void:
	gamemode_selector.add_gamemodes(Gamemode.get_modes() )
	update_components()

func set_battle(new_battle: Battle) -> void:
	if battle != null:
		_disconnect_signals(battle)
	if new_battle != null:
		_connect_signals(new_battle)
	battle = new_battle
	update_components()

func _connect_signals(new_battle: Battle) -> void:
	new_battle.gamemode_changed.connect(gamemode_selector.set_gamemode)
	new_battle.display_name_changed.connect(_on_battle_display_name_changed)

func _disconnect_signals(old_battle: Battle) -> void:
	old_battle.gamemode_changed.disconnect(gamemode_selector.set_gamemode)
	old_battle.display_name_changed.disconnect(_on_battle_display_name_changed)

func update_components() -> void:
	if not is_node_ready():
		return
	battle_settings.battle = battle
	team_settings.battle = battle
	team_stats.battle = battle
	chat_box.battle = battle
	name_label.text = battle.display_name if battle != null else DEFAULT_NAME
	gamemode_selector.mode = battle.gamemode if battle != null else null
	start_button.disabled = battle == null

func _on_battle_display_name_changed(new_name: String) -> void:
	name_label.text = new_name

func _on_start_game_button_pressed() -> void:
	battle.start()

func _on_gamemode_selector_gamemode_selected(gamemode: Gamemode) -> void:
	battle.gamemode = gamemode

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"lobby"):
		visible = battle != null and battle.lobby_enabled and not visible
