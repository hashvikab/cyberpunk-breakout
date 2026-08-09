extends Node2D

@export var player_scene: PackedScene = preload("res://scenes/player.tscn")
@onready var players_container: Node2D = $players
@onready var spawns = $spawn_points
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner # Make sure path matches your node!

var spawn_points

func _ready():
	spawn_points = spawns.get_children()
	
	# Tell MultiplayerSpawner to use our custom function to create players on ALL devices
	spawner.spawn_function = _custom_spawn_player

	if multiplayer.is_server():
		await get_tree().create_timer(0.2).timeout
		spawn_players()

# This function runs automatically on Host AND Clients when spawner.spawn() is called
func _custom_spawn_player(data: Dictionary) -> Node:
	var player_instance = player_scene.instantiate()
	player_instance.name = str(data.peer_id)
	player_instance.global_position = data.position
	return player_instance

func spawn_players():
	var peer_ids = NetworkManager.players.keys()
	peer_ids.sort()
	
	for i in range(peer_ids.size()):
		var peer_id = peer_ids[i]
		var spawn_pos = Vector2.ZERO
		
		if i < spawn_points.size():
			spawn_pos = spawn_points[i].global_position
			
		# spawner.spawn() sends this dictionary to ALL clients automatically
		# (Note: Do NOT call players_container.add_child manually here; spawner handles it!)
		spawner.spawn({"peer_id": peer_id, "position": spawn_pos})
