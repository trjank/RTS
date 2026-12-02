## Do NOT reparent this node, and keep the node path constant.
## Multiplayer needs the same node path for the server and client.
class_name MultiplayerBattle extends Battle

const PLACEHOLDER_NAME := "Anonymous"
const PLACEHOLDER_COLOR := Color.WHITE
const PLACEHOLDER_ICON := Player.Icon.NONE
const DEFAULT_PORT := 0
const DEFAULT_PLAYER_CAP := 16
const SERVER_PEER_ID := 1
const MAX_CONNECTIONS_PER_IP := 2
const AUTH_TIMEOUT_SEC := 5.0
const SESSION_ID_BYTES := 16

enum NetworkError {
	OK,
	ALREADY_CONNECTED,
	FAILED
}
enum Authorization {
	WHITELIST,
	BLACKLIST
}

var authorization := Authorization.WHITELIST:
	set = set_authorization
var whitelist := IPSet.new():
	set(__): push_error("(MultiplayerBattle) MultiplayerBattle.whitelist is immutable!")
var blacklist := IPSet.new():
	set(__): push_error("(MultiplayerBattle) MultiplayerBattle.blacklist is immutable!")

var _crypto := Crypto.new()
var _ip_connections: Dictionary[String, int] = {}
var _peer_id_to_players: Dictionary[int, Array] = {}
var _session_id_to_players: Dictionary[PackedByteArray, Array] = {}

static func clear_sessions() -> void:
	Globals.config.erase_section("auth")

func _enter_tree() -> void:
	var api := MultiplayerAPI.create_default_interface() as SceneMultiplayer
	if api == null:
		return push_error("(MultiplayerBattle) Failed to initialize multiplayer")
	get_tree().set_multiplayer(api, get_path() )
	api.auth_timeout = AUTH_TIMEOUT_SEC
	api.peer_connected.connect(_on_peer_connected)
	api.peer_disconnected.connect(_on_peer_disconnected)

func clear_players() -> void:
	super()
	#
	_ip_connections.clear()
	_peer_id_to_players.clear()
	_session_id_to_players.clear()

@rpc("authority", "call_local", "reliable")
func clear_teams() -> void:
	super()

func is_authorized_ip(ip: String) -> bool:
	return (authorization == Authorization.WHITELIST and whitelist.has(ip) ) or (authorization == Authorization.BLACKLIST and not blacklist.has(ip) )

func can_ip_connect(ip: String) -> bool:
	return is_authorized_ip(ip) and _ip_connections.get(ip, 0) < MAX_CONNECTIONS_PER_IP

func get_port() -> int:
	return get_peer().host.get_local_port()

func get_ip(peer_id := SERVER_PEER_ID) -> String:
	return get_peer().get_peer(peer_id).get_remote_address()

func get_whitelist_path() -> String:
	return folder_path.path_join("whitelist.txt")

func get_blacklist_path() -> String:
	return folder_path.path_join("blacklist.txt")

func get_api() -> SceneMultiplayer:
	return multiplayer # Explicit typecast

func get_peer() -> ENetMultiplayerPeer:
	return multiplayer.multiplayer_peer # Explicit typecast

func get_player(player_name: String) -> MultiplayerPlayer:
	return super(player_name) # Explicit typecast

func get_player_from_id(id: int) -> MultiplayerPlayer:
	return super(id) # Explicit typecast

func get_players_from_peer_id(peer_id: int) -> Array[Player]:
	return _peer_id_to_players.get(peer_id, [] as Array[Player] )

func get_players_from_session_id(session_id: PackedByteArray) -> Array[Player]:
	return _session_id_to_players.get(session_id, [] as Array[Player] )

func set_me(new_me: Player) -> bool:
	return super(new_me as MultiplayerPlayer)

func set_authorization(new_authorization: Authorization) -> void:
	authorization = new_authorization
	if not multiplayer.is_server():
		return
	for player in _players:
		_remove_unauthorized_player(_players[player] )
	serverwide_broadcast("Server is now %s only" % Authorization.find_key(authorization) )

func save_whitelist(path := get_whitelist_path() ) -> bool:
	return whitelist.save_txt(path)

func save_blacklist(path := get_blacklist_path() ) -> bool:
	return blacklist.save_txt(path)

func load_whitelist(path := get_whitelist_path() ) -> bool:
	return whitelist.load_txt(path)

func load_blacklist(path := get_blacklist_path() ) -> bool:
	return blacklist.load_txt(path)

func save_files() -> int:
	var error_flags := super()
	if not save_whitelist(): error_flags |= Battle.SaveError.WHITELIST_FAILURE
	if not save_blacklist(): error_flags |= Battle.SaveError.BLACKLIST_FAILURE
	return error_flags

func load_files() -> int:
	var error_flags := super()
	if not load_whitelist(): error_flags |= Battle.SaveError.WHITELIST_FAILURE
	if not load_blacklist(): error_flags |= Battle.SaveError.BLACKLIST_FAILURE
	return error_flags

func bind_commands() -> void:
	super()
	#
	var parser := chat_log.command_parser
	parser.add_command("host_server", host_server, {"<max_players>": TYPE_INT, "<port>": TYPE_INT}, [DEFAULT_PLAYER_CAP, DEFAULT_PORT] )
	parser.add_command("stop_server", stop_server, {} )
	parser.add_command("whitelist", whitelist.add, {"<ip_address>": TYPE_STRING} )
	parser.add_command("unwhitelist", whitelist.remove, {"<ip_address>": TYPE_STRING} )
	parser.add_command("blacklist", blacklist.add, {"<ip_address>": TYPE_STRING} )
	parser.add_command("unblacklist", blacklist.remove, {"<ip_address>": TYPE_STRING} )
	parser.add_command("freeze", freeze_connections, {} )
	parser.add_command("unfreeze", unfreeze_connections, {} )
	parser.add_command("ip", broadcast_ip, {} )

func broadcast_ip() -> void:
	serverwide_broadcast("Server IP: %s" % get_ip() )

func freeze_connections() -> void:
	get_api().refuse_new_connections = true
	serverwide_broadcast("No more players may now join or reconnect")

func unfreeze_connections() -> void:
	get_api().refuse_new_connections = false
	serverwide_broadcast("Players may now join or reconnect")

func _remove_unauthorized_player(player: MultiplayerPlayer) -> void:
	if not is_authorized_ip(player.ip_address):
		remove_player.rpc(player.display_name)
	assert(player.ip_address.is_valid_ip_address() )

func _new_player(player_name: String, color: Color, icon: Player.Icon) -> Player:
	return MultiplayerPlayer.new(player_name, color, icon)

func _remove_disconnected_player(player: MultiplayerPlayer) -> void:
	if player.status == Player.Status.DISCONNECTED:
		remove_player(player.name)
	assert(player.peer_id != SERVER_PEER_ID)

func stop() -> bool:
	for player in _players:
		_remove_disconnected_player(_players[player] )
	return super()

func _set_peer_status(peer_id, status: Player.Status) -> void:
	for player in get_players_from_peer_id(peer_id):
		player.status = status

func _remove_player_from_peer_list(player: MultiplayerPlayer) -> bool:
	var players := get_players_from_peer_id(player.peer_id)
	players.erase(player)
	return not players.is_empty() or _peer_id_to_players.erase(player.session_id)

func _remove_player_from_session(player: MultiplayerPlayer) -> bool:
	var players := get_players_from_session_id(player.session_id)
	players.erase(player)
	return not players.is_empty() or _session_id_to_players.erase(player.session_id)

@rpc("authority", "call_remote", "reliable")
func add_player(player_name: String, color := Color.WHITE, icon := Player.Icon.NONE, peer_id := -1) -> MultiplayerPlayer:
	var player: MultiplayerPlayer = super(player_name, color, icon)
	me = player if me == null and peer_id == get_peer().get_unique_id() else me
	_peer_id_to_players.get_or_add(peer_id, [] as Array[Player] ).append(player)
	player.peer_id = peer_id
	return player

@rpc("authority", "call_local", "reliable")
func remove_player(player_name: String) -> bool:
	var player := get_player(player_name)
	if player == null:
		return false
	if multiplayer.is_server():
		get_peer().disconnect_peer(player.peer_id)
	var peer_removed := _remove_player_from_peer_list(player)
	var session_removed := _remove_player_from_session(player)
	return super(player_name) and peer_removed and session_removed

@rpc("authority", "call_local", "reliable")
func add_bot(team: Team) -> MultiplayerPlayer:
	return super(team)

@rpc("authority", "call_local", "reliable")
func create_team(team_name: String, color := Color.WHITE, max_players := 10) -> Team:
	return super(team_name, color, max_players)

@rpc("authority", "call_local", "reliable")
func remove_team(team_name: String) -> bool:
	return super(team_name)

func read_stashed_session_id() -> PackedByteArray:
	return Globals.config.get_value("auth", get_ip(), PackedByteArray() )

func stash_session_id() -> void:
	if me is MultiplayerPlayer:
		Globals.config.set_value("auth", get_ip(), me.session_id)

func generate_session_id() -> PackedByteArray:
	var session_id := PackedByteArray()
	# Duplicates are near impossible, but handle rare cases anyway
	while session_id.is_empty() or session_id in _session_id_to_players:
		session_id = _crypto.generate_random_bytes(SESSION_ID_BYTES)
	return session_id

func _find_disconnected_player(session_id: PackedByteArray) -> MultiplayerPlayer:
	var players := get_players_from_session_id(session_id)
	var i := players.find_custom(func(player: MultiplayerPlayer) -> bool:
		return player.status == Player.Status.DISCONNECTED)
	return players[i] if i != -1 else null

func _reconnect_player(player: MultiplayerPlayer, peer_id: int) -> void:
	_peer_id_to_players[player.peer_id].erase(player)
	_peer_id_to_players.get_or_add(peer_id, [] as Array[Player] ).append(player)
	player.status = Player.Status.CONNECTED
	player.peer_id = peer_id

func _connect_new_player(peer_id: int, old_session_id := PackedByteArray() ) -> MultiplayerPlayer:
	add_player.rpc(PLACEHOLDER_NAME, PLACEHOLDER_COLOR, PLACEHOLDER_ICON, peer_id)
	var player := add_player(PLACEHOLDER_NAME, PLACEHOLDER_COLOR, PLACEHOLDER_ICON, peer_id)
	player.session_id = generate_session_id() if old_session_id in _session_id_to_players else old_session_id
	get_api().send_auth(peer_id, player.session_id)
	return player

func server_auth(peer_id: int, payload: PackedByteArray) -> void:
	if peer_id == SERVER_PEER_ID:
		return # Server does not need to authenticate itself
	var ip := get_peer().get_peer(peer_id).get_remote_address()
	if payload.size() != SESSION_ID_BYTES or not can_ip_connect(ip):
		return get_api().disconnect_peer(peer_id)
	var player := _find_disconnected_player(payload)
	if player == null:
		player = _connect_new_player(peer_id, payload)
	else: # Verified player from session id
		_reconnect_player(player, peer_id)
	_ip_connections[player.ip_address] -= 1
	_ip_connections[ip] += 1
	player.ip_address = ip
	get_api().complete_auth(peer_id)

func client_auth(peer_id: int, payload: PackedByteArray) -> void:
	if peer_id != SERVER_PEER_ID or payload.size() != SESSION_ID_BYTES:
		return
	me.session_id = payload
	stash_session_id()
	get_api().complete_auth(peer_id)

@rpc("authority", "call_local", "reliable")
func _update_account(player_id: int, new_display_name: String, new_color: Color, new_icon: Player.Icon) -> void:
	var player := get_player_from_id(player_id)
	if player == null:
		return push_error("(MultiplayerBattle) Missing player #%d for account update" % player_id)
	player.display_name = new_display_name
	player.color = new_color
	player.icon = new_icon

@rpc("any_peer", "call_remote", "reliable")
func _request_update_account(player_id: int, new_display_name: String, new_color: Color, new_icon: Player.Icon) -> void:
	if not multiplayer.is_server() or not can_update_account():
		return # Invalid request
	var peer_id := multiplayer.get_remote_sender_id()
	var player := get_player_from_id(player_id)
	if player == null or (peer_id != SERVER_PEER_ID and peer_id != player.peer_id):
		return # User is masquerading as another player
	_update_account.rpc(player_id, new_display_name, new_color, new_icon)

func update_account() -> void:
	if me == null or not can_update_account():
		return # This is just a client-side check, also need a server-side check
	if multiplayer.is_server():
		return _update_account.rpc(SERVER_PEER_ID, me.id, Account.me.name, Account.me.color, Account.me.icon)
	_request_update_account.rpc_id(SERVER_PEER_ID, me.id, Account.me.name, Account.me.color, Account.me.icon)

func join_server(address: String, port := DEFAULT_PORT) -> NetworkError:
	if get_peer() != null and get_peer().get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED and address == get_ip(SERVER_PEER_ID):
		return NetworkError.ALREADY_CONNECTED
	leave_server()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return NetworkError.FAILED
	get_api().auth_callback = client_auth
	get_api().multiplayer_peer = peer
	get_api().send_auth(SERVER_PEER_ID, read_stashed_session_id() )
	chat_log.parse_commands = false
	return NetworkError.OK

func _connect_server_owner() -> void:
	# Server owner bypasses authentication, so we handle it here
	add_player.rpc(Account.me.name, Account.me.color, Account.me.icon, SERVER_PEER_ID)
	add_player(Account.me.name, Account.me.color, Account.me.icon, SERVER_PEER_ID)

func host_server(max_players := DEFAULT_PLAYER_CAP, port := DEFAULT_PORT) -> NetworkError:
	if multiplayer.is_server() and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return NetworkError.ALREADY_CONNECTED
	leave_server()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, max_players) != OK:
		return NetworkError.FAILED
	get_api().auth_callback = server_auth
	get_api().multiplayer_peer = peer
	chat_log.parse_commands = true
	if not OS.has_feature("dedicated_export"):
		_connect_server_owner()
	broadcast("Server hosted on port %d" % get_port() )
	return NetworkError.OK

func leave_server() -> void:
	if multiplayer.is_server():
		return
	chat_log.clear()
	clear_players()
	clear_teams()
	get_peer().close()

func stop_server() -> void:
	if not multiplayer.is_server():
		return
	serverwide_broadcast("Shutting down server...")
	clear_players()
	clear_teams()
	get_peer().close()

func _try_disconnect_player(player: MultiplayerPlayer) -> void:
	if multiplayer.is_server() and get_status() != Status.RUNNING:
		return remove_player.rpc(player.display_name)
	player.status = Player.Status.DISCONNECTED

func _on_peer_disconnected(peer_id: int) -> void:
	for player in get_players_from_peer_id(peer_id):
		_try_disconnect_player(player)
	assert(peer_id in _peer_id_to_players)

func _on_peer_connected(peer_id: int) -> void:
	for player in get_players_from_peer_id(peer_id):
		player.status = Player.Status.CONNECTED
	assert(not multiplayer.is_server() or peer_id in _peer_id_to_players)

@rpc("authority", "call_local", "reliable")
func push_message(sender_id: int, sender: String, content: String, type := ChatLogMessage.Type.TEXT) -> bool:
	return super(sender_id, sender, content, type)

@rpc("authority", "call_local", "reliable")
func broadcast(content: String, type := ChatLogMessage.Type.TEXT) -> bool:
	return super(content, type)

@rpc("any_peer", "call_remote", "reliable")
func _request_push_message(sender_id: int, sender: String, content: String, type: ChatLogMessage.Type) -> void:
	var from := get_player_from_id(sender_id)
	if not multiplayer.is_server() or from == null or from.peer_id != multiplayer.get_remote_sender_id():
		return # Invalid sender or receiver
	push_message.rpc(sender_id, sender, content, type)

@rpc("any_peer", "call_remote", "reliable")
func _request_broadcast(sender_id: int, content: String, type: ChatLogMessage.Type) -> void:
	var from := get_player_from_id(sender_id)
	if not multiplayer.is_server() or from == null or from.peer_id != multiplayer.get_remote_sender_id() or not from.is_admin:
		return # Invalid sender or receiver
	broadcast.rpc(content, type)

@rpc("any_peer", "call_remote", "reliable")
func _request_disconnect_player(player_name: String, from_id: int) -> void:
	var from := get_player_from_id(from_id)
	if not multiplayer.is_server() or not has_player(player_name) or from.peer_id != multiplayer.get_remote_sender_id() or not from.is_admin:
		return # Invalid sender, receiver, or target
	remove_player.rpc(player_name)

func push_serverwide_message(sender_id: int, sender: String, content: String, type := ChatLogMessage.Type.TEXT) -> void:
	if multiplayer.is_server():
		push_message.rpc(sender_id, sender, content, type)
	else: # Need to forward the request to the server
		_request_push_message.rpc_id(SERVER_PEER_ID, sender_id, sender, content, type)

func send_serverwide_message(content: String, type := ChatLogMessage.Type.TEXT) -> void:
	if me == null:
		return push_error("(MultiplayerBattle) Must join a server to send a message!")
	push_serverwide_message(me.id, me.display_name, content, type)

## Must have admin permissions on the server to work
func serverwide_broadcast(content: String, type := ChatLogMessage.Type.TEXT) -> void:
	if multiplayer.is_server():
		broadcast.rpc(content, type)
	else: # Need to forward the request to the server
		_request_broadcast.rpc_id(SERVER_PEER_ID, content, type)

## Must have admin permissions on the server to work
func disconnect_player(player_name: String) -> void:
	if multiplayer.is_server():
		return remove_player.rpc(player_name)
	if me == null:
		return push_error("(MultiplayerBattle) Need to be a server admin to disconnect a player!")
	_request_disconnect_player.rpc_id(SERVER_PEER_ID, player_name, me.id)
