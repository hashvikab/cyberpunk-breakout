extends Control

@onready var dial1 = $dial1
@onready var dial2 = $dial2
@onready var dial3 = $dial3
@onready var dial4 = $dial4

signal minigame_completed(success)

func _ready() -> void:
	dial1.dial_completed.connect(_dial1_completed)
	dial2.dial_completed.connect(_dial2_completed)
	dial3.dial_completed.connect(_dial3_completed)
	dial4.dial_completed.connect(_dial4_completed)
	
	dial1.start_dial()

func _dial1_completed(success):
	if success:
		await get_tree().create_timer(0.5).timeout
		dial2.start_dial()
	else:
		minigame_success(false)

func _dial2_completed(success):
	if success:
		await get_tree().create_timer(0.5).timeout
		dial3.start_dial()
	else:
		minigame_success(false)

func _dial3_completed(success):
	if success:
		await get_tree().create_timer(0.5).timeout
		dial4.start_dial()
	else:
		minigame_success(false)

func _dial4_completed(success):
	minigame_success(success)

func minigame_success(success):
	minigame_completed.emit(success)
	queue_free()
