extends Control

@onready var dial1 = $dial1
@onready var dial2 = $dial2
@onready var dial3 = $dial3
@onready var dial4 = $dial4

@export_range(1, 5, 1) var level: int = 1

var dial_levels = {
	1: [1, 1, 2, 2],
	2: [1, 2, 2, 2],
	3: [1, 2, 2, 3],
	4: [2, 2, 3, 3],
	5: [2, 3, 3, 3]
}

signal minigame_completed(success)

func _ready() -> void:
	dial1.dial_completed.connect(_dial1_completed)
	dial2.dial_completed.connect(_dial2_completed)
	dial3.dial_completed.connect(_dial3_completed)
	dial4.dial_completed.connect(_dial4_completed)
	
	var levels = dial_levels[level]
	dial1.level = levels[0]
	dial2.level = levels[1]
	dial3.level = levels[2]
	dial4.level = levels[3]
	
	if level > 3:
		dial1.target_width -= (level - 3)*0.05
		dial2.target_width -= (level - 3)*0.05
		dial3.target_width -= (level - 3)*0.05
		dial4.target_width -= (level - 3)*0.05
	
	dial1.start_dial()

func _dial1_completed(success):
	if success:
		await get_tree().create_timer(0.25).timeout
		dial2.start_dial()
	else:
		minigame_success(false)

func _dial2_completed(success):
	if success:
		await get_tree().create_timer(0.25).timeout
		dial3.start_dial()
	else:
		minigame_success(false)

func _dial3_completed(success):
	if success:
		await get_tree().create_timer(0.25).timeout
		dial4.start_dial()
	else:
		minigame_success(false)

func _dial4_completed(success):
	minigame_success(success)

func minigame_success(success):
	minigame_completed.emit(success)
	queue_free()
