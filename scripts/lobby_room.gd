extends Control

@onready var ready_button: Button = $HBoxContainer/VBoxContainer/ready
@onready var start_button: Button = $VBoxContainer/start_game
@onready var code_label: Label = $VBoxContainer/code_label
@onready var change_button: Button = $HBoxContainer/VBoxContainer/change

# Put your 4 rects into an Array so we can easily loop through them
@onready var player_bars: Array[ColorRect] = [
	$players/player1/bar1,
	$players/player2/bar2,
	$players/player3/bar3,
	$players/player4/bar4,
	$players/player5/bar5
]

@onready var icons: Array[TextureRect] = [
	$players/player1/icon,
	$players/player2/icon,
	$players/player3/icon,
	$players/player4/icon,
	$players/player5/icon
]

var is_ready: bool = false

func _ready():
	# Display room code or status
	if multiplayer.is_server():
		code_label.text = "Lobby Code: " + NetworkManager.current_room_code
		start_button.visible = true # Only host sees Start Game button
	else:
		code_label.text = "Connected to Host!"
		start_button.visible = false

	# Connect signals
	ready_button.pressed.connect(_on_ready_pressed)
	change_button.pressed.connect(_on_change_pressed)
	start_button.pressed.connect(_on_start_pressed)
	NetworkManager.player_list_updated.connect(update_ui)
	
	# Initial UI refresh
	update_ui()

func _on_ready_pressed():
	is_ready = !is_ready
	ready_button.text = "Unready" if is_ready else "Ready"
	
	# Tell NetworkManager to update our state across the network
	NetworkManager.rpc("set_player_ready", is_ready)

func _on_change_pressed():
	NetworkManager.rpc("change_archetype")

func _on_start_pressed():
	NetworkManager.rpc("start_game")

func update_ui():
	# 1. Reset all bars to default RED and hide unused bars
	for bar in player_bars:
		bar.color = Color.RED
		bar.visible = false
	for icon in icons:
		icon.visible = false
	
	
	# 2. Get sorted list of connected player IDs
	var peer_ids = NetworkManager.players.keys()
	peer_ids.sort()

	# 3. Assign each connected player to a bar
	for i in range(peer_ids.size()):
		if i >= player_bars.size():
			break # Don't exceed the number of available bars
			
		var player_id = peer_ids[i]
		var player_info = NetworkManager.players[player_id]
		var current_bar = player_bars[i]
		var current_icon = icons[i]
		
		# Show the bar because a player occupies this slot
		current_bar.visible = true
		current_icon.visible = true
		
		# Turn bar GREEN if player is ready, RED if not
		if player_info["ready"]:
			current_bar.color = Color.GREEN
		else:
			current_bar.color = Color.RED

	# 4. Enable "Start Game" button only if ALL connected players are ready
	if multiplayer.is_server():
		check_all_ready()

func check_all_ready():
	var all_ready = true
	for player_id in NetworkManager.players:
		if not NetworkManager.players[player_id]["ready"] or NetworkManager.players[player_id]["archetype"] == 0:
			all_ready = false
			break
			
	# Host can only press Start if everyone is ready
	start_button.disabled = not all_ready
