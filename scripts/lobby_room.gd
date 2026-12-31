extends Control
# please do not touch this code even idk how it works

@onready var ready_button: Button = $player_details_panel/ready
@onready var start_button: Button = $start_game_panel/start_game
@onready var code_label: Label = $start_game_panel/code_label

@export var archetype_buttons: Array[Button]

# icon for the current player
@onready var current_acrhe_icon : TextureRect = $player_details_panel/icon

@export_group("Archetype Icons")
@export var default_icon: Texture2D
@export var tank_icon: Texture2D
@export var hacker_icon: Texture2D
@export var engineer_icon: Texture2D
@export var diplomat_icon: Texture2D

# order matters: the index is the archetype number (0-4)
@onready var archetype_icons: Array[Texture2D] = [
	default_icon,
	tank_icon,
	hacker_icon,
	engineer_icon,
	diplomat_icon
]

# Put your 4 rects into an Array so we can easily loop through them
@onready var player_bars: Array[ColorRect] = [
	$players/player1/bar1,
	$players/player2/bar2,
	$players/player3/bar3,
	$players/player4/bar4
]

@onready var icons: Array[TextureRect] = [
	$players/player1/icon,
	$players/player2/icon,
	$players/player3/icon,
	$players/player4/icon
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
	
	# Wire up each button to send its index (1, 2, 3, 4)
	for i in range(archetype_buttons.size()):
		var arche_id = i + 1
		archetype_buttons[i].pressed.connect(func(): _on_archetype_button_pressed(arche_id))
	
	# Connect signals
	ready_button.pressed.connect(_on_ready_pressed)
	start_button.pressed.connect(_on_start_pressed)
	NetworkManager.player_list_updated.connect(update_ui)
	NetworkManager.player_list_updated.connect(update_menu_buttons)
	
	# Initial UI refresh
	update_ui()
	update_menu_buttons()

func _on_ready_pressed():
	is_ready = !is_ready
	ready_button.text = "Unready" if is_ready else "Ready"
	
	# Tell NetworkManager to update our state across the network
	NetworkManager.rpc("set_player_ready", is_ready)

func _on_archetype_button_pressed(arche_id: int):
	# Request this archetype from NetworkManager
	NetworkManager.rpc("select_archetype", arche_id)

func _on_start_pressed():
	NetworkManager.rpc("start_game", 0)

func update_menu_buttons():
	var local_id = multiplayer.get_unique_id()
	if not NetworkManager.players.has(local_id):
		return
	
	# Get the local player's currently selected archetype integer
	var my_archetype = NetworkManager.players[local_id]["archetype"]
	
	# set the current icon to the selected archetype icon
	current_acrhe_icon.texture = archetype_icons[my_archetype]
	
	for i in range(archetype_buttons.size()):
		var arche_id = i + 1
		var btn = archetype_buttons[i]
	
		# Check who owns this archetype
		var is_mine = (my_archetype == arche_id)
		
		var taken_by_other = false
		for peer_id in NetworkManager.players:
			if peer_id != local_id and NetworkManager.players[peer_id]["archetype"] == arche_id:
				taken_by_other = true
				break
	
		# Update UI based on selection status:
		if is_mine:
			btn.disabled = true
			btn.get_child(1).visible = true
			
		elif taken_by_other:
			btn.disabled = true
			btn.get_child(0).visible = true
			
		else:
			btn.disabled = false
			btn.get_child(0).visible = false
			btn.get_child(1).visible = false

func update_ui():
	# 1. Reset all bars to default RED and hide unused bars and icons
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
		
		# set the respective icon to the selected archetype
		var arche_id = player_info["archetype"]
		current_icon.texture = archetype_icons[arche_id]
		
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
