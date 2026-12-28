# master script for all levels

class_name BaseLevel
extends Node2D

# Array of preloaded character scenes matching the integer archetype: tank, hacker, medic, diplomat
@export var archetype_scenes: Array[PackedScene] = [
	preload("res://scenes/player_archetype_scenes/tank_player.tscn"),
	preload("res://scenes/player_archetype_scenes/hacker_player.tscn"),
	preload("res://scenes/player_archetype_scenes/engineer_player.tscn"),
	preload("res://scenes/player_archetype_scenes/diplomat_player.tscn")
]

# References to nodes inside the level scene tree
# (Every level scene using this script MUST have nodes with these exact names)
@onready var players_container: Node2D = $y_sorting/players
@onready var spawns: Node2D = $player_spawn_points
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner

var spawn_points: Array[Node] = []

func _ready():
	spawn_points = spawns.get_children()
	
	# custom spawner function so that players spawn accordingly
	spawner.spawn_function = _custom_spawn_player

	# only the Host/Server executes the spawn order
	if multiplayer.is_server():
		# Wait 0.2 seconds to guarantee all connected clients finish loading this level scene
		await get_tree().create_timer(0.2, false).timeout
		spawn_players()

# CUSTOM SPAWN FUNCTION
func _custom_spawn_player(data: Dictionary) -> Node:
	var arche_id: int = data.archetype
	var selected_scene: PackedScene = archetype_scenes[arche_id-1]
	var player_instance: Node2D = selected_scene.instantiate()
	
	# setting node name to peer_id string enables set_multiplayer_authority(name.to_int())
	player_instance.name = str(data.peer_id)
	
	# Set player's starting coordinates to their designated spawn marker position
	player_instance.global_position = data.position
	
	# Returning player_instance lets MultiplayerSpawner attach it to $players automatically
	return player_instance

func spawn_players():
	# Get list of connected peer IDs and sort for consistent spawn order
	var peer_ids: Array = NetworkManager.players.keys()
	peer_ids.sort()
	
	# Loop through every connected player in the game
	for i in range(peer_ids.size()):
		var peer_id: int = peer_ids[i]
		var spawn_pos: Vector2 = Vector2.ZERO
		var arche_id: int = NetworkManager.players[peer_id]["archetype"]
		var spawn_index: int = arche_id - 1
		
		# Check if a marker exists for this archetype in $spawn_points
		if spawn_index >= 0 and spawn_index < spawn_points.size():
			spawn_pos = spawn_points[spawn_index].global_position
		else:
			# Safety fallback: if no marker exists for this archetype, fallback to index i
			if i < spawn_points.size():
				spawn_pos = spawn_points[i].global_position
			
		# Call spawner.spawn() -> Packages this data and tells ALL clients to execute _custom_spawn_player()
		spawner.spawn({
			"peer_id": peer_id, 
			"position": spawn_pos,
			"archetype": arche_id
		})
