extends CanvasLayer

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

# Circles spawn only inside this rectangle (assign in the Inspector)
@export var spawn_area: TextureRect

# Where the preview circle sits, measured from the screen centre
@export var preview_offset: Vector2 = Vector2(0, 150)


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
var completed: bool = false

# The feedback label's placement from the editor
var home_position: Vector2
var home_size: Vector2
var home_min_size: Vector2

# The door sprite and popup state
var background: Sprite2D
var opening: bool = true


# -----------------------------
# INITIALISE GAME
# -----------------------------

func _ready():

	randomize()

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
	score_label.size = Vector2(200, 48)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.text = ""
	score_label.hide()

	home_position = feedback_label.position
	home_size = feedback_label.size
	home_min_size = feedback_label.custom_minimum_size

	# Extra width from styling spreads evenly to both sides
	feedback_label.grow_horizontal = Control.GROW_DIRECTION_BOTH

	style_label(feedback_label, 22)
	style_label(score_label, 24)

	center_background()

	add_outline()
	show_preview()
	open_popup()


# -----------------------------
# LAYOUT AND STYLE
# -----------------------------

func center_background():

	background = find_child("background_image", true, false) as Sprite2D

	if background == null:
		push_warning("background_image not found")
		return

	var x = get_viewport().get_visible_rect().get_center().x

	# A non-centred sprite is positioned by its left edge
	if not background.centered:
		x -= background.get_rect().size.x * background.global_scale.x / 2.0

	background.global_position.x = x


func style_label(label: Label, font_size: int):

	var panel = StyleBoxFlat.new()
	panel.bg_color = Color(0.02, 0.06, 0.14, 0.85)
	panel.border_color = Color(0.1, 0.85, 1.0)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(12)
	panel.shadow_color = Color(0.1, 0.85, 1.0, 0.25)
	panel.shadow_size = 10

	label.add_theme_stylebox_override("normal", panel)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.85, 0.97, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.2, 0.35))
	label.add_theme_constant_override("outline_size", 6)


# Black frame with a soft shadow behind the door
func add_outline():

	if background == null:
		return

	# Thickness in screen pixels, whatever the sprite's scale is
	var px = 1.0 / absf(background.global_scale.x)
	var rect = background.get_rect().grow(8.0 * px)

	var style = StyleBoxFlat.new()
	style.bg_color = Color.BLACK
	style.set_corner_radius_all(int(14.0 * px))
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = int(30.0 * px)

	var frame = Panel.new()
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.show_behind_parent = true
	frame.position = rect.position
	frame.size = rect.size
	background.add_child(frame)


# Shrinks the label to its text and puts it just above the door
func fit_feedback_above_image():

	feedback_label.custom_minimum_size = Vector2.ZERO
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	feedback_label.reset_size()

	if background == null:
		return

	var door: Rect2 = background.get_global_transform() * background.get_rect()

	feedback_label.global_position = Vector2(
		door.get_center().x - feedback_label.size.x / 2.0,
		maxf(door.position.y - feedback_label.size.y - 24.0, 10.0)
	)

	# Score sits to the left of the door
	score_label.global_position = Vector2(
		maxf(door.position.x - score_label.size.x - 24.0, 10.0),
		maxf(door.position.y, 10.0)
	)


# -----------------------------
# POPUP ANIMATION
# -----------------------------

# Slides the whole menu up from the bottom of the screen
func open_popup():

	opening = true
	offset.y = get_viewport().get_visible_rect().size.y

	var tween = create_tween()
	tween.tween_property(self, "offset:y", 0.0, 0.45)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished

	opening = false


func close_popup():

	var tween = create_tween()
	tween.tween_property(self, "offset:y", get_viewport().get_visible_rect().size.y, 0.3)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished

	queue_free()


# -----------------------------
# PREVIEW CIRCLE
# -----------------------------

func show_preview():

	game_arena.setup(target_radius, perfect_range, great_range)
	game_arena.global_position = get_viewport().get_visible_rect().get_center() + preview_offset
	game_arena.update_ring(0.0)  # no closing ring in the preview
	game_arena.set_game_active(true)


# -----------------------------
# START GAME
# -----------------------------

func start_game():

	current_round = 0
	score = 0

	game_active = true
	waiting_for_next = false

	score_label.show()

	update_score()

	feedback_label.text = "Get Ready!"
	fit_feedback_above_image()

	start_round()


# -----------------------------
# RANDOM CIRCLE POSITION
# -----------------------------

func get_random_position() -> Vector2:

	# Falls back to the whole screen if no spawn area is assigned
	var rect: Rect2 = get_viewport().get_visible_rect()

	if spawn_area:
		rect = spawn_area.get_global_rect()

	# Keep the whole starting ring inside the rectangle
	var margin = starting_ring_radius

	var pos = rect.get_center()

	if rect.size.x > margin * 2.0:
		pos.x = randf_range(rect.position.x + margin, rect.end.x - margin)

	if rect.size.y > margin * 2.0:
		pos.y = randf_range(rect.position.y + margin, rect.end.y - margin)

	return pos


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
	game_arena.global_position = get_random_position()

	feedback_label.text = "Round " + str(current_round)
	fit_feedback_above_image()
	feedback_label.add_theme_color_override("font_color", Color(0.85, 0.97, 1.0))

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
	fit_feedback_above_image()

	var result_colors = {
		"Perfect": Color(0.2, 1.0, 0.55),
		"Great": Color(0.1, 0.85, 1.0),
		"Good": Color(1.0, 0.85, 0.3),
		"Miss": Color(1.0, 0.35, 0.4)
	}
	feedback_label.add_theme_color_override("font_color", result_colors[result])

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

	# Blocks click-to-restart while the result is on screen
	completed = true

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
			+ "\nYou need " + str(unlock_score) + " points!"
		)

	# Back to the start-screen spot for the result
	feedback_label.custom_minimum_size = home_min_size
	feedback_label.size = home_size
	feedback_label.position = home_position
	feedback_label.add_theme_color_override(
		"font_color",
		Color(0.2, 1.0, 0.55) if unlocked else Color(1.0, 0.35, 0.4)
	)

	minigame_finished.emit(unlocked, score)

	# Let the player see the result
	await get_tree().create_timer(1.5).timeout

	if unlocked:
		# Ask the host to move everyone
		NetworkManager.request_level_finished.rpc_id(1)
	else:
		# Close the minigame; the trigger opens a new one to retry
		close_popup()


# -----------------------------
# START GAME ON CLICK
# -----------------------------

func _unhandled_input(event):

	if game_active or completed or opening:
		return

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			start_game()

	elif event is InputEventScreenTouch:

		if event.pressed:
			start_game()
