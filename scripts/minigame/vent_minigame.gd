extends Control

@onready var dial1 = $dial1
@onready var dial2 = $dial2
@onready var dial3 = $dial3
@onready var dial4 = $dial4

@onready var round_label = $round_label
@onready var instruction_label = $Instructions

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
	
	round_label.visible = false
	round_label.label_settings.font_color = Color.WHITE
	round_label.label_settings.font_size = 16
	instruction_label.position.y = 200
	await get_tree().create_timer(1.0).timeout
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(instruction_label, "position:y", 50, 1.0)
	tween.chain().tween_callback(func():dial1.start_dial())
	
	await get_tree().create_timer(1.0).timeout
	round_label.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		round_label.text = "Cancelled"
		round_label.position.y = 300
		round_label.label_settings.font_size = 50
		await get_tree().create_timer(0.25).timeout
		minigame_completed.emit(false)
		queue_free()

func _dial1_completed(success):
	if success:
		round_label.text = "Round 2"
		await get_tree().create_timer(0.25).timeout
		dial2.start_dial()
	else:
		minigame_success(false)

func _dial2_completed(success):
	if success:
		round_label.text = "Round 3"
		await get_tree().create_timer(0.25).timeout
		dial3.start_dial()
	else:
		minigame_success(false)

func _dial3_completed(success):
	if success:
		round_label.text = "Round 4"
		await get_tree().create_timer(0.25).timeout
		dial4.start_dial()
	else:
		minigame_success(false)

func _dial4_completed(success):
	minigame_success(success)

func minigame_success(success):
	if success:
		round_label.label_settings.font_color = Color.GREEN
		round_label.text = "Vent Unlocked"
	else:
		round_label.label_settings.font_color = Color.RED
		round_label.text = "Failed"
	
	round_label.position.y = 300
	round_label.label_settings.font_size = 50
	await get_tree().create_timer(0.5).timeout
	minigame_completed.emit(success)
	queue_free()
