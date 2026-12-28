# tank archetype abilities code

extends BasePlayer

@onready var attack_hitbox = $Attack_hitbox

var attack_available = true
var attack_damage = 20
var attack_cooldown = 1.5
var attack_cooldown_timer = 0.0

func _ready():
	super._ready()
	health = max_health
	player_type = "Tank"

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	if !attack_available:
		attack_cooldown_timer += delta
		if attack_cooldown_timer >= attack_cooldown:
			attack_available = true
			attack_cooldown_timer = 0
	
	if direction != Vector2.ZERO:
		attack_hitbox.rotation = direction.angle()
	
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("primary_ability") and attack_available:
		attack()

func attack():
	var enemies = attack_hitbox.get_overlapping_bodies()
	if enemies.is_empty():
		return
	
	attack_available = false
	attack_cooldown_timer = 0
	for enemy in enemies:
		if enemy.is_in_group("Enemies"):
			enemy.rpc("take_damage", attack_damage)
