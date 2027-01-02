extends Node
# please do not touch this code even idk how it works

const PORT = 8910
var peer = ENetMultiplayerPeer.new()

# Stores connected players: { peer_id: { "name": String, "ready": bool, "health": int, "archetype": int} }
var players = {}
var current_room_code = ""
signal player_list_updated
var max_players = 4

var fade: ColorRect
var lobby = "res://scenes/lobby_room.tscn"

var current_level = 0
var levels: Array[String] = [
	"res://scenes/levels/level_0.tscn",
	"res://scenes/levels/level_finished.tscn"
]

func _ready():
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	# black overlay that survives scene changes
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)

func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(fade, "modulate:a", alpha, 0.15)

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
func start_game(level: int):
	get_tree().paused = false
	get_tree().change_scene_to_file(levels[level])
	await get_tree().process_frame
	await get_tree().process_frame
	_fade_to(0.0)

# Called when a player clicks "Ready"
@rpc("any_peer", "call_local", "reliable")
func set_player_ready(is_ready: bool):
	if not multiplayer.is_server():
		return
	var sender_id = multiplayer.get_remote_sender_id()
	# If called locally on host
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	
	if not players.has(sender_id):
		return
	# Require an archetype before allowing Ready
	if is_ready and players[sender_id]["archetype"] == 0:
		return
	
	players[sender_id]["ready"] = is_ready
	rpc("sync_player_list", players)

# Called when player clicks the respective archetype in the selection panel
# {0 : no selection, 1 : tank, 2 : hacker, 3 : engineer, 4 : diplomat}
@rpc("any_peer", "call_local", "reliable")
func select_archetype(requested_id: int):
	if not multiplayer.is_server():
		return
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	
	if not players.has(sender_id):
		return
	if requested_id < 0 or requested_id > 4:
		return
	
	var current_id: int = players[sender_id]["archetype"]
	if requested_id == current_id:
		return
	
	# Enforce unique picks for non-zero archetypes
	if requested_id != 0:
		for peer_id in players:
			if peer_id != sender_id and players[peer_id]["archetype"] == requested_id:
				return
	
	players[sender_id]["archetype"] = requested_id
	# Reset ready state if archetype changes or is cleared
	players[sender_id]["ready"] = false
	rpc("sync_player_list", players)


# Secret key to scramble the IP bytes (Choose any 4 random numbers between 1 and 255)
const SECRET_KEY: Array[int] = [0x5A, 0x3F, 0x91, 0xC4]
const BASE32_ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"

# Converts local IP to a 6-character room code
func ip_to_code(ip_str: String) -> String:
	var parts = ip_str.split(".")
	if parts.size() != 4: return ""
	
	# We only encode the last 2 octets of local IPs (e.g. 192.168.X.Y) plus a salt
	var salt = randi_range(1, 255)
	var byte1 = parts[2].to_int() ^ SECRET_KEY[2] ^ salt
	var byte2 = parts[3].to_int() ^ SECRET_KEY[3] ^ salt
	
	# Pack 3 bytes (Salt, Scrambled Octet 3, Scrambled Octet 4) into a 24-bit integer
	var packed_val: int = (salt << 16) | (byte1 << 8) | byte2
	
	# Convert 24-bit integer to 5 Base32 characters (5 bits per character)
	var code = ""
	for i in range(5):
		var index = (packed_val >> (20 - (i * 5))) & 0x1F
		code += BASE32_ALPHABET[index]
		
	return code

# Decodes a 6-character room code back into an IP address
func code_to_ip(code_str: String) -> String:
	code_str = code_str.strip_edges().to_upper()
	if code_str.length() < 5: return ""
	
	# Decode Base32 characters back into a 24-bit integer
	var packed_val: int = 0
	for i in range(5):
		var char_idx = BASE32_ALPHABET.find(code_str[i])
		if char_idx == -1: return "" # Invalid character
		packed_val = (packed_val << 5) | char_idx
		
	# Unpack the 3 bytes
	var salt = (packed_val >> 16) & 0xFF
	var byte1 = (packed_val >> 8) & 0xFF
	var byte2 = packed_val & 0xFF
	
	# Unscramble octets
	var orig_octet3 = str(byte1 ^ SECRET_KEY[2] ^ salt)
	var orig_octet4 = str(byte2 ^ SECRET_KEY[3] ^ salt)
	
	# Reconstruct local subnet IP (assumes standard local network prefix)
	var local_prefix = _get_local_ip().split(".")
	return local_prefix[0] + "." + local_prefix[1] + "." + orig_octet3 + "." + orig_octet4

func _get_local_ip() -> String:
	for ip in IP.get_local_addresses():
		if not ip.begins_with("127.") and not ip.begins_with("169.254.") and "." in ip:
			return ip
	return "127.0.0.1"

# new stuffff
# --- Level loading ---
var changing_level := false
var unloaded_peers := {}

func load_level(level: int) -> void:
	if not multiplayer.is_server() or changing_level or level < 0 or level >= levels.size():
		return
	changing_level = true

	# 1. Freeze and fade out on everyone
	freeze_level.rpc()
	await get_tree().create_timer(0.2).timeout

	# 2. Remove players
	var container = get_tree().current_scene.get_node_or_null("y_sorting/players")
	if container:
		for p in container.get_children():
			p.queue_free()
	await get_tree().create_timer(0.1).timeout

	# 3. Unload everywhere and wait for all peers
	unloaded_peers.clear()
	unload_level.rpc()
	while not players.keys().all(func(id): return unloaded_peers.has(id)):
		await get_tree().process_frame
	await get_tree().process_frame

	# 4. Load
	current_level = level
	start_game.rpc(level)
	changing_level = false

@rpc("authority", "call_local", "reliable")
func unpause() -> void:
	var level = get_tree().current_scene
	for area in level.find_children("*", "Area2D", true, false):
		area.monitoring = false
	# stop sending updates for anything this machine controls
	for sync in level.find_children("*", "MultiplayerSynchronizer", true, false):
		if sync.is_multiplayer_authority():
			sync.public_visibility = false
	get_tree().paused = false

@rpc("authority", "call_local", "reliable")
func freeze_level() -> void:
	get_tree().paused = true
	_fade_to(1.0)
	for sync in get_tree().current_scene.find_children("*", "MultiplayerSynchronizer", true, false):
		if sync.is_multiplayer_authority():
			sync.public_visibility = false

@rpc("authority", "call_local", "reliable")
func unload_level() -> void:
	var screen = get_tree().root.get_node_or_null("GameOver")
	if screen:
		screen.queue_free()
	get_tree().unload_current_scene()
	confirm_unloaded.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func confirm_unloaded() -> void:
	var id = multiplayer.get_remote_sender_id()
	unloaded_peers[id if id != 0 else 1] = true

@rpc("any_peer", "call_local", "reliable")
func request_level_finished() -> void:
	if multiplayer.is_server():
		load_level(levels.find("res://scenes/levels/level_finished.tscn"))
