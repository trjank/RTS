class_name TrainingGrounds extends Battle

func _ready() -> void:
	super()
	#
	gamemode = SandboxMode
	lobby.gamemode_selector.clear()
	lobby.gamemode_selector.add_gamemode(SandboxMode)
	lobby.team_settings.show_default_team = false
	map = Map.from_json("res://map/presets/empty.json")
	#me.spawn_ship(globals.client.fleet.)
	me = add_player("Developer", Color.RED, Player.Icon.SKULL)
	me.fleet = copy_fleet(Account.me.fleet)
	me.team = get_team("Testers")
	add_player("Training dummy", Color.WHITE, Player.Icon.NONE)
	host = me

func _on_main_state_changed(new_state: Main.State) -> void:
	if new_state == Main.State.TRAINING_GROUNDS:
		print("(TrainingGrounds) Status: %s" % StartError.find_key(start() ) )
	else: # Reset the battle when the player leaves
		stop()
