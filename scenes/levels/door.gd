extends Sprite2D

## Drag your circles minigame .tscn here in the Inspector.
@export var minigame_scene: PackedScene

@onready var area: Area2D = $Area2D

var player_in_range := false
var minigame: Node = null


func _ready() -> void:
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player_in_range and minigame == null:
		start_minigame()
		get_viewport().set_input_as_handled()


func start_minigame() -> void:
	if minigame_scene == null:
		push_warning("No minigame scene assigned in the Inspector.")
		return

	# The CanvasLayer keeps the minigame on screen, wherever the camera is.
	var layer := CanvasLayer.new()
	minigame = minigame_scene.instantiate()
	layer.add_child(minigame)
	get_tree().current_scene.add_child(layer)

	# When the minigame closes, remove the layer and allow replaying.
	minigame.tree_exited.connect(_on_minigame_closed.bind(layer))


func _on_minigame_closed(layer: CanvasLayer) -> void:
	minigame = null
	layer.queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Players"):
		player_in_range = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Players"):
		player_in_range = false
