extends Control

const ROWS := 6
const COLS := 5

const WORD_LIST := [
	"APPLE", "BRAVE", "CRANE", "DRIFT", "EMBER",
	"FLAME", "GRAPE", "HOUSE", "IVORY", "JOKER",
	"KNIFE", "LEMON", "MANGO", "NIGHT", "OCEAN",
	"PIANO", "QUEST", "RIVER", "STORM", "TIGER"
]

const COLOR_EMPTY   := Color("#121213")
const COLOR_BORDER  := Color("#3a3a3c")
const COLOR_ACTIVE  := Color("#565758")
const COLOR_ABSENT  := Color("#3a3a3c")
const COLOR_PRESENT := Color("#b59f3b")
const COLOR_CORRECT := Color("#538d4e")

@onready var board_grid: GridContainer = $CenterContainer/VBoxContainer/BoardGrid
@onready var status_label: Label = $CenterContainer/VBoxContainer/StatusLabel
@onready var restart_button: Button = $CenterContainer/VBoxContainer/RestartButton

var tiles: Array[Array] = []
var target_word: String = ""
var current_row: int = 0
var current_col: int = 0
var game_over: bool = false

func _ready() -> void:
	restart_button.pressed.connect(_start_new_game)
	_collect_tiles()
	_start_new_game()

func _collect_tiles() -> void:
	var children := board_grid.get_children()
	for r in range(ROWS):
		var row_tiles: Array[Panel] = []
		for c in range(COLS):
			var idx := r * COLS + c
			if idx < children.size() and children[idx] is Panel:
				row_tiles.append(children[idx])
		tiles.append(row_tiles)

func _start_new_game() -> void:
	target_word = WORD_LIST.pick_random()
	current_row = 0
	current_col = 0
	game_over = false
	status_label.text = ""
	restart_button.visible = false

	for r in range(ROWS):
		for c in range(COLS):
			_set_tile_visual(tiles[r][c], "", COLOR_EMPTY, COLOR_BORDER)

func _unhandled_key_input(event: InputEvent) -> void:
	if game_over or not event.is_pressed() or event.is_echo():
		return
	if not event is InputEventKey:
		return

	if event.keycode == KEY_BACKSPACE:
		_remove_letter()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		_submit_guess()
	elif event.unicode >= 65 and event.unicode <= 90:
		_add_letter(char(event.unicode))
	elif event.unicode >= 97 and event.unicode <= 122:
		_add_letter(char(event.unicode).to_upper())

func _add_letter(letter: String) -> void:
	if current_col >= COLS:
		return
	_set_tile_visual(tiles[current_row][current_col], letter, COLOR_EMPTY, COLOR_ACTIVE)
	current_col += 1

func _remove_letter() -> void:
	if current_col <= 0:
		return
	current_col -= 1
	_set_tile_visual(tiles[current_row][current_col], "", COLOR_EMPTY, COLOR_BORDER)

func _submit_guess() -> void:
	if current_col < COLS:
		status_label.text = "Not enough letters"
		return

	status_label.text = ""
	var guess := ""
	for c in range(COLS):
		guess += _get_tile_label(tiles[current_row][c]).text

	var states := [COLOR_ABSENT, COLOR_ABSENT, COLOR_ABSENT, COLOR_ABSENT, COLOR_ABSENT]
	var letter_counts := {}
	for ch in target_word:
		letter_counts[ch] = letter_counts.get(ch, 0) + 1

	# Pass 1: Exact matches (Green)
	for c in range(COLS):
		if guess[c] == target_word[c]:
			states[c] = COLOR_CORRECT
			letter_counts[guess[c]] -= 1

	# Pass 2: Misplaced letters (Yellow)
	for c in range(COLS):
		if states[c] == COLOR_CORRECT:
			continue
		var ch := guess[c]
		if letter_counts.get(ch, 0) > 0:
			states[c] = COLOR_PRESENT
			letter_counts[ch] -= 1

	for c in range(COLS):
		_set_tile_visual(tiles[current_row][c], guess[c], states[c], states[c])

	if guess == target_word:
		status_label.text = "Splendid!"
		_end_game()
	elif current_row == ROWS - 1:
		status_label.text = "Word was: " + target_word
		_end_game()
	else:
		current_row += 1
		current_col = 0

func _end_game() -> void:
	game_over = true
	restart_button.visible = true

func _get_tile_label(panel: Panel) -> Label:
	for child in panel.get_children():
		if child is Label:
			return child
	return null

func _set_tile_visual(panel: Panel, text: String, bg_color: Color, border_color: Color) -> void:
	var label := _get_tile_label(panel)
	if label:
		label.text = text
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
