# diplomat archetype abilities code

extends BasePlayer

var max_health = 100.0 # initial health of the archetype
var divert_duration = 5.0

var divert_ability_cooldown = 5.0
var divert_ability_cooldown_timer = 0.0
var divert_available = true

var divert_cam_scene = preload("res://scenes/player_ability_scenes/diplomat_control_area.tscn")
var using_divert_ability = false

func ready():
	super._ready()
	health = max_health

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	if !divert_available:
		divert_ability_cooldown_timer += delta
		if divert_ability_cooldown_timer >= divert_ability_cooldown:
			divert_available = true
			divert_ability_cooldown_timer = 0.0
	
	if using_divert_ability:
		velocity = Vector2.ZERO
	
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not is_multiplayer_authority():
		return
	
	if event.is_action_pressed("primary_ability") and !using_divert_ability and divert_available:
		using_divert_ability = true
		var scene = divert_cam_scene.instantiate()
		scene.global_position = global_position
		scene.duration = divert_duration
		scene.diplomat = self
		get_tree().current_scene.add_child(scene)

func divert_ability_end():
	using_divert_ability = false
	divert_available = false
	divert_ability_cooldown_timer = 0.0
	$Camera2D.make_current()
