extends Node

signal main_ready
@warning_ignore("unused_signal")
signal keybinds_changed(action: StringName)
@warning_ignore("unused_signal")
signal map_added(map: Map)
@warning_ignore("unused_signal")
signal map_removed(map: Map)

enum Layer {
	NONE = 0,
	CAMERA = 1 << 0,
	UNITS = 1 << 1,
	SHIPS = 1 << 2,
	PROJECTILES = 1 << 3,
	SCENERY = 1 << 4,
	PARTS = 1 << 5,
	EVERYTHING = CAMERA | UNITS | SHIPS | PROJECTILES | SCENERY | PARTS
}

const LOAD_LIMIT_SHIPS := 100
const LOAD_LIMIT_FLEETS := 100
const LOAD_LIMIT_UNIT_LOGIC := 100
const MIN_VOLUME := 0.0
const MAX_VOLUME := 100.0
const DEFAULT_VOLUME := 50.0
const NUM_SINGLEPLAYER_SAVES := 5
const DEFAULT_DB_ID := 1
## NOTE: Keep configs local to avoid code injection
const CONFIG_PATH := "user://settings.cfg"
const DEFAULT_MAP_FOLDER := "res://map/presets/"
# For roman numeral conversions
const ROMAN_ONES: PackedStringArray = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
const ROMAN_TENS: PackedStringArray = ["", "X", "XX", "XXX", "XL", "L", "LX", "LXX", "LXXX", "XC"]

var main: Main:
	set = set_main
var config := ConfigFile.new()
var ship_db := ShipDatabase.new(DEFAULT_DB_ID)
var unit_logic_db := UnitLogicDatabase.new(DEFAULT_DB_ID)
var ship_db_path := "user://ship_db.db"
var unit_logic_path := "user://unit_logic_db.db"

var volume := DEFAULT_VOLUME:
	set = set_volume
var music_volume := DEFAULT_VOLUME:
	set = set_music_volume

func set_main(new_main: Main) -> void:
	main = new_main
	main_ready.emit()

func set_volume(new_volume: float) -> void:
	volume = clampf(new_volume, MIN_VOLUME, MAX_VOLUME)

func set_music_volume(new_music_volume: float) -> void:
	music_volume = clampf(new_music_volume, MIN_VOLUME, MAX_VOLUME)

func _init() -> void:
	ship_db.register()
	config.load(CONFIG_PATH)
	load_ship_db()
	load_unit_logic_db()
	load_input_map()
	load_config()

func _ready() -> void:
	MapSelector.load_folder(DEFAULT_MAP_FOLDER)

func load_ship_db() -> void:
	ship_db.load_file(ship_db_path)
	ship_db.load_ships(LOAD_LIMIT_SHIPS)
	ship_db.load_fleets(LOAD_LIMIT_FLEETS)
	print("(Globals) Loaded %d ships and %d fleets" % [ship_db.count_loaded_ships(), ship_db.count_loaded_fleets() ] )

func load_unit_logic_db() -> void:
	unit_logic_db.load_file(unit_logic_path)
	unit_logic_db.load_unit_logic(LOAD_LIMIT_UNIT_LOGIC)
	print("Globals Loaded %d unit logic" % unit_logic_db.count_loaded_unit_logic() )

func load_account() -> void:
	Account.me.name = config.get_value("player", "name", "Unnamed")
	Account.me.clan = config.get_value("player", "clan", "")
	Account.me.color = config.get_value("player", "color", Color.WHITE)
	Account.me.icon = config.get_value("player", "icon", Player.Icon.NONE)
	Account.me.fleet = Fleet.from_uid(config.get_value("player", "fleet_id", -1) )

func load_settings() -> void:
	volume = config.get_value("sound", "volume", DEFAULT_VOLUME)
	music_volume = config.get_value("sound", "music_volume", DEFAULT_VOLUME)

func load_config() -> void:
	load_account()
	load_settings()

func save_account() -> void:
	config.set_value("player", "name", Account.me.name)
	config.set_value("player", "clan", Account.me.clan)
	config.set_value("player", "color", Account.me.color)
	config.set_value("player", "icon", Account.me.icon)
	config.set_value("player", "fleet_id", Account.me.fleet.get_uid() if Account.me.fleet != null else -1)

func save_settings() -> void:
	config.set_value("sound", "volume", volume)
	config.set_value("sound", "music_volume", music_volume)

func save_config() -> void:
	save_account()
	save_settings()

func _load_input_map_actions(action: StringName, events: Array) -> void:
	InputMap.action_erase_events(action)
	#
	for event in events:
		InputMap.action_add_event(action, event)
	assert(InputMap.has_action(action) )

func load_input_map() -> void:
	if not config.has_section("keybinds"):
		return
	for action in config.get_section_keys("keybinds"):
		_load_input_map_actions(action, config.get_value("keybinds", action) )
	Keybind.load_from_input_map()
	print("(Globals) Loaded InputMap")

func save_input_map() -> void:
	config.erase_section("keybinds")
	#
	for action in Keybind.get_custom_actions():
		config.set_value("keybinds", action, InputMap.action_get_events(action) )
	print("(Globals) Saved InputMap")

## Supports numbers between 1 and 99 (inclusive)
func roman_numeral(number: int) -> String:
	return ROMAN_TENS[number / 10] + ROMAN_ONES[number % 10] if 0 < number and number < 100 else String.num_int64(number)

## Returns time in microseconds
func benchmark(function: Callable) -> int:
	var start := Time.get_ticks_usec()
	await function.call()
	var end := Time.get_ticks_usec()
	return end - start

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST:
		return
	save_input_map()
	save_config()
	config.save(CONFIG_PATH)
