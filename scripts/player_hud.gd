extends CanvasLayer

@onready var health_fill = $healthbar/health
@onready var primary_cooldown = $primary_ability_bar/primary_ability_cooldown
@onready var player = get_parent()
var player_type = null

func _ready() -> void:
	if not player.is_multiplayer_authority():
		queue_free()
		return
	
	if player.is_in_group("Tank"):
		player_type = "Tank"
	elif player.is_in_group("Hacker"):
		player_type = "Hacker"
	elif player.is_in_group("Engineer"):
		player_type = "Engineer"
	elif player.is_in_group("Diplomat"):
		player_type = "Diplomat"
	player.health_changed.connect(update_health)

func _process(_delta):
	if player_type == "Tank":
		pass
	elif player_type == "Hacker":
		if player.stun_ability_available == false:
			primary_cooldown.scale.y = player.stun_ability_cooldown_timer/player.stun_ability_cooldown
	elif player_type == "Engineer":
		pass
	elif player_type == "Diplomat":
		if !player.divert_available:
			primary_cooldown.scale.y = player.divert_ability_cooldown_timer/player.divert_ability_cooldown

func update_health():
	health_fill.scale.x = player.health/player.max_health
