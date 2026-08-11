extends Node
# please do not touch this code even idk how it works

const PORT = 8910
var peer = ENetMultiplayerPeer.new()

# Stores connected players: { peer_id: { "name": String, "ready": bool, "health": int, "archetype": int} }
var players = {}
var current_room_code = ""
signal player_list_updated
var max_players = 5

var lobby = "res://scenes/lobby_room.tscn"
var start_level = "res://scenes/levels/level_1.tscn"

func _ready():
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func create_lobby() -> String:
	var error = peer.create_server(PORT, max_players)
	if error != OK:
		print("Failed to start server: ", error)
		return ""
	
	multiplayer.multiplayer_peer = peer
	
	# Host's unique peer ID is always 1
	players[1] = {"name": "Host", "ready": false, "health": 100, "archetype": 0}
	
	# Get host's local IP address and convert to code
	var host_ip = _get_local_ip()
	current_room_code = ip_to_code(host_ip)
	
	# Switch to Lobby scene
	get_tree().change_scene_to_file(lobby)
	print(current_room_code)
	return current_room_code

func join_lobby(code: String):
	var target_ip = code_to_ip(code)
	if target_ip.is_empty():
		print("Invalid room code!")
		return
	
	var error = peer.create_client(target_ip, PORT)
	if error != OK:
		print("Failed to connect: ", error)
		return
	
	multiplayer.multiplayer_peer = peer
	get_tree().change_scene_to_file(lobby)

func _on_peer_connected(id):
	# When someone connects, register them on the server and send the full list to everyone
	if multiplayer.is_server():
		players[id] = {"name": "Player " + str(id), "ready": false, "health": 100, "archetype": 0}
		# Send updated list to all players
		rpc("sync_player_list", players)

func _on_peer_disconnected(id):
	players.erase(id)
	if multiplayer.is_server():
		rpc("sync_player_list", players)
	player_list_updated.emit()

# --- RPC Sync Functions ---

# Broadcast the full player dictionary to every client
@rpc("authority", "call_local", "reliable")
func sync_player_list(new_players_dict: Dictionary):
	players = new_players_dict
	player_list_updated.emit()

@rpc("authority", "call_local", "reliable")
func start_game():
	get_tree().change_scene_to_file(start_level)

# Called when a player clicks "Ready"
@rpc("any_peer", "call_local", "reliable")
func set_player_ready(is_ready: bool):
	var sender_id = multiplayer.get_remote_sender_id()
	# If called locally on host
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
		
	if players.has(sender_id):
		players[sender_id]["ready"] = is_ready
		
	# If this is the host receiving the call, tell all clients to update
	if multiplayer.is_server():
		rpc("sync_player_list", players)

# Called when player clicks the respective archetype in the selection panel
# {0 : no selection, 1 : tank, 2 : hacker, 3 : medic, 4 : diplomat}
@rpc("any_peer", "call_local", "reliable")
func select_archetype(requested_id: int):
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
		
	# ONLY the Server validates and assigns choices
	if multiplayer.is_server():
		var is_taken = false
		
		# Check if ANY OTHER player already has this archetype
		for peer_id in players:
			if peer_id != sender_id and players[peer_id]["archetype"] == requested_id:
				is_taken = true
				break
				
		# If available, set it and sync to everyone
		if not is_taken:
			players[sender_id]["archetype"] = requested_id
			rpc("sync_player_list", players)

# IP Converters
func ip_to_code(ip_str: String) -> String:
	var parts = ip_str.split(".")
	if parts.size() != 4: return ""
	var code = ""
	for part in parts:
		code += "%02X" % part.to_int()
	return code

func code_to_ip(code_str: String) -> String:
	code_str = code_str.strip_edges().to_upper()
	if code_str.length() != 8: return ""
	var parts = []
	for i in range(0, 8, 2):
		parts.append(str(code_str.substr(i, 2).hex_to_int()))
	return ".".join(parts)

func _get_local_ip() -> String:
	for ip in IP.get_local_addresses():
		if not ip.begins_with("127.") and not ip.begins_with("169.254.") and "." in ip:
			return ip
	return "127.0.0.1"
