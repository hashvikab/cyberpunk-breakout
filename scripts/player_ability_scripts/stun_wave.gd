extends Node2D

@onready var stun_area_shape = $stun_area/CollisionShape2D.shape

var stun_range = 200.0
var stun_wave_speed = 10
var stun_time = 2.0

func _ready() -> void:
	stun_area_shape.radius = 0.1

func _physics_process(_delta: float) -> void:
	stun_area_shape.radius += stun_wave_speed
	
	# this has to be changed based on the size of the final art
	$Sprite2D.scale = Vector2(1, 1) * stun_area_shape.radius/3000 * 2
	
	if stun_area_shape.radius >= stun_range:
		self.queue_free()

func _on_stun_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		body.stun(stun_time)
