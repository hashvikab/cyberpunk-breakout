
extends Control

# -----------------------------
# GAME SETTINGS
# -----------------------------

@export var total_rounds: int = 4

@export var starting_ring_radius: float = 120.0
@export var target_radius: float = 55.0

@export var shrink_duration: float = 1.5

# Accuracy windows
@export var perfect_range: float = 5.0
@export var great_range: float = 12.0
@export var good_range: float = 25.0

# Door unlock score
@export var unlock_score: int = 325


# -----------------------------
# SIGNALS
# -----------------------------

signal door_unlocked
signal minigame_finished(unlocked: bool, final_score: int)


# -----------------------------
# NODE REFERENCES
# -----------------------------

@onready var game_arena = $"minigame_background/Game Arena"
@onready var feedback_label = $"minigame_background/Feedback Label"
@onready var score_label = $"minigame_background/Score Label"


# -----------------------------
# GAME VARIABLES
# -----------------------------

var current_round: int = 0
var score: int = 0

var elapsed_time: float = 0.0
var current_duration: float = 1.5

var ring_radius: float = 120.0

var game_active: bool = false
var waiting_for_next: bool = false


# -----------------------------
# INITIALISE GAME
# -----------------------------

func _ready():

	randomize()

	#var screen_size = get_viewport_rect().size
#
	## Instruction screen
	#feedback_label.position = Vector2(
		#screen_size.x / 2.0 - 250,
		#screen_size.y / 2.0 - 120
	#)
#
	#feedback_label.size = Vector2(500, 240)

	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	feedback_label.text = (
        "HOW TO PLAY\n\n"
		+ "Tap circles right as their outer rings close in!\n"
		+ "Time your taps to score Perfect, Great or Good.\n\n"
		+ "CLICK ANYWHERE TO START"
	)

	# Score label
	score_label.position = Vector2(30, 30)
	score_label.size = Vector2(200, 40)
	score_label.text = ""


# -----------------------------
# START GAME
# -----------------------------

func start_game():

	current_round = 0
	score = 0

	game_active = true
	waiting_for_next = false

	feedback_label.position = Vector2(
		feedback_label.position.x,
		40
	)

	feedback_label.size = Vector2(300, 60)

	update_score()

	feedback_label.text = "Get Ready!"

	start_round()


# -----------------------------
# RANDOM CIRCLE POSITION
# -----------------------------

func get_random_position() -> Vector2:

	var screen_size = get_viewport_rect().size

	var margin = starting_ring_radius + 20.0

	var random_x = screen_size.x / 2.0
	var random_y = screen_size.y / 2.0

	if screen_size.x > margin * 2.0:
		random_x = randf_range(
			margin,
			screen_size.x - margin
		)

	if screen_size.y > margin * 2.0:
		random_y = randf_range(
			margin,
			screen_size.y - margin
		)

	return Vector2(random_x, random_y)


# -----------------------------
# START EACH ROUND
# -----------------------------

func start_round():

	current_round += 1

	if current_round > total_rounds:
		end_game()
		return

	elapsed_time = 0.0

	ring_radius = starting_ring_radius

	var difficulty = 1.0 + (current_round - 1) * 0.08

	current_duration = shrink_duration / difficulty

	# Random position
	game_arena.position = get_random_position()

	feedback_label.text = "Round " + str(current_round)

	game_arena.scale = Vector2.ONE
	game_arena.update_ring(ring_radius)
	game_arena.set_game_active(true)


# -----------------------------
# SHRINKING ANIMATION
# -----------------------------

func _process(delta):

	if not game_active:
		return

	if waiting_for_next:
		return

	elapsed_time += delta

	var progress = elapsed_time / current_duration

	progress = clamp(progress, 0.0, 1.0)

	ring_radius = lerp(
		starting_ring_radius,
		target_radius,
		progress
	)

	game_arena.update_ring(ring_radius)

	if progress >= 1.0:
		register_result("Miss")


# -----------------------------
# PLAYER INPUT
# -----------------------------

func _input(event):

	if not game_active:
		return

	if waiting_for_next:
		return

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			check_timing()

	elif event is InputEventScreenTouch:

		if event.pressed:
			check_timing()


# -----------------------------
# CHECK TIMING
# -----------------------------

func check_timing():

	var difference = abs(ring_radius - target_radius)

	if difference <= perfect_range:
		register_result("Perfect")

	elif difference <= great_range:
		register_result("Great")

	elif difference <= good_range:
		register_result("Good")

	else:
		register_result("Miss")


# -----------------------------
# REGISTER RESULT
# -----------------------------

func register_result(result: String):

	if waiting_for_next:
		return

	waiting_for_next = true

	match result:

		"Perfect":
			score += 100
			feedback_label.text = "PERFECT! +100"

		"Great":
			score += 75
			feedback_label.text = "GREAT! +75"

		"Good":
			score += 40
			feedback_label.text = "GOOD! +40"

		"Miss":
			feedback_label.text = "MISS!"

	update_score()

	# Pop animation
	if result != "Miss":
		await game_arena.play_pop()
	else:
		game_arena.set_game_active(false)

	await get_tree().create_timer(0.5).timeout

	waiting_for_next = false

	if game_active:
		start_round()


# -----------------------------
# UPDATE SCORE
# -----------------------------

func update_score():

	score_label.text = "Score: " + str(score)


# -----------------------------
# END GAME / DOOR UNLOCK
# -----------------------------

func end_game():

	game_active = false

	game_arena.set_game_active(false)

	var unlocked = score >= unlock_score

	if unlocked:

		feedback_label.text = (
            "DOOR UNLOCKED!\n"
			+ "Final Score: " + str(score)
		)

		door_unlocked.emit()

	else:

		feedback_label.text = (
            "DOOR LOCKED!\n\n"
			+ "Final Score: " + str(score)
			+ "\nYou need 325 points!"
		)

	minigame_finished.emit(unlocked, score)


# -----------------------------
# RESTART GAME
# -----------------------------

func _unhandled_input(event):

	if game_active:
		return

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			start_game()

	elif event is InputEventScreenTouch:

		if event.pressed:
			start_game()
