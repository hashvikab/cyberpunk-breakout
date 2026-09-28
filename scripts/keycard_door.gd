extends StaticBody2D

# Synchronized state across all clients via MultiplayerSynchronizer
var is_open: bool = false:
	set(value):
		is_open = value
		_update_door_state()

# door rules
@export var requires_keycard: bool = false
@export_enum("Any:0", "Tank:1", "Hacker:2", "Engineer:3", "Diplomat:4") var required_archetype: int = 0

# Track players currently inside the interaction area (Host-only tracking)
var players_in_range: Array[int] = []

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var sprite: TextureRect = $TextureRect # Or AnimatedSprite2D / AnimationPlayer

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		var peer_id = body.name.to_int()
		if not players_in_range.has(peer_id):
			players_in_range.append(peer_id)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		var peer_id = body.name.to_int()
		players_in_range.erase(peer_id)

func interact(_interacting_player: Node2D):
	rpc("open_requested")

# Called directly from BasePlayer's _try_interact() via area.rpc("interact_requested")
@rpc("any_peer", "call_local", "reliable")
func open_requested():
	# only the host evaluates the door conditions
	if not multiplayer.is_server() || is_open:
		return
	
	# Identify the player who sent the request
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id() # Local Host
	
	# check if the player is actually in range of the door
	if not players_in_range.has(sender_id):
		print("Door: Player ", sender_id, " not in range")
		return
	
	# archetype detection
	if required_archetype > 0:
		var player_archetype = NetworkManager.players[sender_id]["archetype"]
		if player_archetype != required_archetype:
			print("Door: Player is not the required archetype: ", required_archetype)
			return
	
	# execute keycard checks here
	if requires_keycard:
		return
	
	# All checks passed so open the door and update for all clients
	is_open = true
	rpc("sync_door_state", true)


# updates the door state on all clients
@rpc("authority", "call_local", "reliable")
func sync_door_state(new_state):
	is_open = new_state

# updates the door state (open/close)
func _update_door_state():
	if not is_node_ready():
		await ready
	
	if collision_shape:
		collision_shape.disabled = is_open
		print("DOOR OPENED")

	# Visual update: adjust opacity/visibility or trigger an animation
	if sprite:
		sprite.modulate.a = 0.3 if is_open else 1.0
