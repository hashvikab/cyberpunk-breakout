extends Node2D

@export var detection_radius = 800
@export var speed = 400

@onready var moving_cam = $moving_cam
@onready var selection_circle = $selection_circle

var selected_texture: Texture2D = preload("res://sprites/diplomat_enemy_select.png")
var marker_texture: Texture2D = preload("res://sprites/diplomat_enemy_marker.png")

var enemies : Array[Node]
var selected_enemy = null
var index = 0
var locked = false
var direction
var diplomat
var duration = 5.0
var waiting_for_release = false

func _ready() -> void:
	$moving_cam/Camera2D.make_current()
	diplomat.find_child("player_hud").visible = false

func _draw():
	draw_arc(Vector2.ZERO, detection_radius, 0, TAU, 64, Color("000000", 0.5), 12.0)
	draw_arc(Vector2.ZERO, detection_radius, 0, TAU, 64, Color("#A78BFA", 0.5), 6.0)

func _physics_process(delta):
	if not locked:
		var input_direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		var new_position = moving_cam.global_position + input_direction * speed * delta
		var offset = new_position - global_position
		if offset.length() > detection_radius:
			offset = offset.normalized() * detection_radius
		moving_cam.global_position = global_position + offset
	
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
	if event.is_action_pressed("diplomat_divert_cancel"):
		ability_end("cancel")
	
	if event.is_action_pressed("diplomat_enemy_select"):
		if locked:
			locked = false
			selection_circle.texture = marker_texture
			$instructions/selected_text.visible = false
		index += 1
	
	if event.is_action_pressed("diplomat_enemy_lock") and selected_enemy != null:
		locked = true
		selection_circle.texture = selected_texture
		$instructions/selected_text.visible = true
		waiting_for_release = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") != Vector2.ZERO
	
	if locked:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if direction == Vector2.ZERO:
			waiting_for_release = false
		elif not waiting_for_release:
			selected_enemy.rpc("divert", direction, duration)
			ability_end("divert")

func ability_end(type):
	diplomat.divert_ability_end(type)
	diplomat.find_child("player_hud").visible = true
	self.queue_free()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		enemies.append(body)

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("Enemies"):
		enemies.erase(body)

func _on_button_pressed() -> void:
	$instructions/how_to_use.visible = not $instructions/how_to_use.visible
