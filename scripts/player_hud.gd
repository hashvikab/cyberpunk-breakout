extends CanvasLayer

@onready var health_fill = $healthbar/health
@onready var primary_cooldown = $primary_ability_bar/primary_ability_cooldown
@onready var engineer_heal_levels = $primary_ability_bar/engineer_levels
@onready var player = get_parent()
var player_type = null

func _ready() -> void:
	if not player.is_multiplayer_authority():
		queue_free()
		return
	
	if player.is_in_group("Tank"):
		player_type = "Tank"
		engineer_heal_levels.visible = false
	elif player.is_in_group("Hacker"):
		player_type = "Hacker"
		engineer_heal_levels.visible = false
	elif player.is_in_group("Engineer"):
		player_type = "Engineer"
		engineer_heal_levels.visible = true
	elif player.is_in_group("Diplomat"):
		player_type = "Diplomat"
		engineer_heal_levels.visible = false
	player.health_changed.connect(update_health)

func _process(_delta):
	if player_type == "Tank":
		if player.attack_available == false:
			primary_cooldown.scale.y = player.attack_cooldown_timer/player.attack_cooldown
	elif player_type == "Hacker":
		if player.stun_ability_available == false:
			primary_cooldown.scale.y = player.stun_ability_cooldown_timer/player.stun_ability_cooldown
	elif player_type == "Engineer":
		if player.heals != player.max_heals:
			primary_cooldown.scale.y = (player.heals + (player.heal_ability_cooldown_timer/player.heal_ability_cooldown))/player.max_heals
	elif player_type == "Diplomat":
		if !player.divert_available:
			primary_cooldown.scale.y = player.divert_ability_cooldown_timer/player.divert_ability_cooldown

func update_health():
	health_fill.scale.x = player.health/player.max_health
