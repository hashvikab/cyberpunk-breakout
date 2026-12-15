# medic archetype abilities code

extends BasePlayer

var heal_radius = 300.0
var heal_amount = 10.0
var max_heals = 4.0
var heals : float = max_heals
var heal_ability_cooldown = 3.0
var heal_ability_cooldown_timer = 0.0
var recharging = false

func _ready():
	super._ready()
	health = max_health

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	if recharging and heals < max_heals:
		heal_ability_cooldown_timer += delta
		if heal_ability_cooldown_timer >= heal_ability_cooldown:
			heal_ability_cooldown_timer = 0
			heals += 1
	
	if recharging and heals == max_heals:
		recharging = false
	
	print(heals)
	
	move_and_slide()

func _unhandled_input(event):
	super._unhandled_input(event)
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("engineer_heal_ability"):
		heal_ability.rpc()

@rpc("any_peer", "call_local", "reliable")
func heal_ability():
	if not multiplayer.is_server():
		return
	
	if heals <= 0:
		return
	
	var players = get_tree().get_nodes_in_group("Players")
	for player in players:
		if heals == 1:
			break
		if player != self and global_position.distance_to(player.global_position) <= heal_radius:
			if player.health < player.max_health:
				player.heal(heal_amount)
				heals -= 1
	
	while heals > 0 and health < max_health:
		await get_tree().create_timer(0.25).timeout
		heal(heal_amount)
		heals -= 1
	
	if heals == 0:
		heal_ability_cooldown_timer = 0
	
	recharging = true
