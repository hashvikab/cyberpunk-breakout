extends Node2D

@export var detection_radius = 200
@export var speed = 400

@onready var moving_cam = $moving_cam
@onready var selection_circle = $selection_circle

var enemies : Array[Node]
var selected_enemy = null
var index = 0
var locked = false
var direction
var diplomat
var duration = 5.0

func _ready() -> void:
	$moving_cam/Camera2D.make_current()

func _physics_process(delta):
	if not locked:
		var input_direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		moving_cam.position += input_direction * speed * delta
	
	if index >= enemies.size():
		index = 0
	
	if not locked:
		if not enemies.is_empty():
			selected_enemy = enemies[index]
			selection_circle.visible = true
		else:
			index = 0
			selected_enemy = null
			selection_circle.visible = false
	
	if selected_enemy != null:
		selection_circle.global_position = selected_enemy.global_position

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("diplomat_enemy_select"):
		if locked:
			locked = false
		index += 1
	
	if event.is_action_pressed("diplomat_enemy_lock") and selected_enemy != null:
		locked = true
	
	if locked:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		print(direction)
		if direction != Vector2.ZERO:
			selected_enemy.rpc("divert", direction, duration)
			ability_end()

func ability_end():
	diplomat.divert_ability_end()
	self.queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		enemies.append(body)

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		enemies.erase(body)
