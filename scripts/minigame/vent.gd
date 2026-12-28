extends StaticBody2D

# Synchronized state across all clients via MultiplayerSynchronizer
var is_open: bool = false:
	set(value):
		is_open = value
		_update_door_state()

var players_on_side1: Array[Node2D] = []
var players_on_side2: Array[Node2D] = []
var minigame_running = false

@export var vent_map: TileMapLayer

@onready var sprite: TextureRect = $TextureRect
@onready var pos1 = $side1.global_position
@onready var pos2 = $side2.global_position

@export_range(1, 5, 1) var level: int = 1

var minigame_scene: PackedScene = preload("res://scenes/minigames/vent_minigame.tscn")

func _on_side_1_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		if not players_on_side1.has(body):
			players_on_side1.append(body)

func _on_side_1_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_on_side1.erase(body)

func _on_side_2_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		if not players_on_side1.has(body):
			players_on_side2.append(body)

func _on_side_2_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		players_on_side2.erase(body)

func interact(interacting_player: Node2D):
	if minigame_running:
		return
	
	if not is_open:
		if not interacting_player.is_in_group("Engineer"):
			return
		
		if players_on_side1.has(interacting_player) or players_on_side2.has(interacting_player):
			start_minigame(interacting_player)
	else:
		if players_on_side1.has(interacting_player):
			interacting_player.global_position = pos2
			players_on_side2.append(interacting_player)
			players_on_side1.erase(interacting_player)
		
		elif players_on_side2.has(interacting_player):
			interacting_player.global_position = pos1
			players_on_side1.append(interacting_player)
			players_on_side2.erase(interacting_player)

func start_minigame(interacting_player: Node2D):
	minigame_running = true
	var minigame = minigame_scene.instantiate()
	minigame.minigame_completed.connect(_on_minigame_completed)
	minigame.level = level
	interacting_player.get_node("player_hud").add_child(minigame)
	interacting_player.vent_minigame_playing = true

func _on_minigame_completed(success):
	minigame_running = false
	get_tree().get_first_node_in_group("Engineer").vent_minigame_playing = false
	if success:
		rpc("open_requested")

@rpc("any_peer", "call_local", "reliable")
func open_requested():
	# only the host evaluates the door conditions
	if not multiplayer.is_server() || is_open:
		return
	
	is_open = true
	rpc("sync_vent_state", true)


# updates the door state on all clients
@rpc("authority", "call_local", "reliable")
func sync_vent_state(new_state):
	is_open = new_state
	vent_map.visible = true

# updates the door state (open/close)
func _update_door_state():
	if not is_node_ready():
		await ready

	# Visual update: adjust opacity/visibility or trigger an animation
	if sprite:
		sprite.modulate.a = 0.3 if is_open else 1.0
