# hacker archetype abilities code

extends BasePlayer

var max_health = 100.0

var stun_ability_cooldown = 5.0
var stun_ability_cooldown_timer = 0.0
var stun_ability_available = true
var enemy_stun_time = 2.0

@onready var stun_wave_scene = preload("res://scenes/player_ability_scenes/stun_wave.tscn")

func _ready():
	super._ready()
	health = max_health
	take_damage(0)

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	if !stun_ability_available:
		stun_ability_cooldown_timer += delta
		if stun_ability_cooldown_timer >= stun_ability_cooldown:
			stun_ability_available = true
			stun_ability_cooldown_timer = 0.0
	
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("primary_ability") and stun_ability_available:
		stun_ability_available = false
		stun_ability_cooldown_timer = 0.0
		AbilityManager.rpc("spawn_stun_wave", global_position, enemy_stun_time)
