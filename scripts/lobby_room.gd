extends Control

const COLOR_READY_BORDER := Color(0.16, 0.92, 0.36, 1.0)
const COLOR_NOT_READY_BORDER := Color(0.95, 0.22, 0.22, 1.0)
const COLOR_SELECTED_BORDER := Color(0.20, 0.95, 0.45, 1.0)
const COLOR_TAKEN_BORDER := Color(0.75, 0.20, 0.20, 0.85)
const COLOR_DEFAULT_BORDER := Color(0.35, 0.45, 0.58, 0.85)
const COLOR_HOVER_BORDER := Color(0.35, 0.85, 1.0, 1.0)

const ARCHETYPE_INFO := {
	1: {
		"name": "TANK",
		"role": "Frontline Brawler",
		"description": "High-impact melee specialist who holds the line and clears patrolling enemies up close.",
		"ability_title": "ABILITY: Heavy Strike [Q]",
		"ability_desc": "Strikes enemies in front for 20 damage (1.5s cooldown)."
	},
	2: {
		"name": "HACKER",
		"role": "Crowd Control / Tech",
		"description": "Disrupts robotic security systems with electromagnetic pulses to buy the team breathing room.",
		"ability_title": "ABILITY: EMP Stun Wave [Q]",
		"ability_desc": "Emits a pulse that stuns nearby enemies for 2s (5s cooldown)."
	},
	3: {
		"name": "ENGINEER",
		"role": "Support / Medic",
		"description": "Keeps the squad alive with field repair charges and handles technical vent repairs.",
		"ability_title": "ABILITY: Field Heal [Q]",
		"ability_desc": "Restores 10 HP to nearby injured allies or self (4 charges, 3s recharge)."
	},
	4: {
		"name": "DIPLOMAT",
		"role": "Stealth / Manipulation",
		"description": "Overrides patrolling enemy routes from afar to create safe paths for the team.",
		"ability_title": "ABILITY: Divert Protocol [Q]",
		"ability_desc": "Remotely select (Q / Space) and redirect patrolling enemies for 5s (5s cooldown)."
	}
}

@onready var ready_button: Button = $player_details_panel/ready
@onready var start_button: Button = $start_game_panel/start_game
@onready var code_label: Label = $start_game_panel/code_label

# Hover info panel nodes
@onready var info_panel: PanelContainer = $archetype_info_panel
@onready var info_name_label: Label = $archetype_info_panel/vbox/header/name_label
@onready var info_role_label: Label = $archetype_info_panel/vbox/header/role_label
@onready var info_status_label: Label = $archetype_info_panel/vbox/header/status_label
@onready var info_desc_label: Label = $archetype_info_panel/vbox/description_label
@onready var info_ability_title_label: Label = $archetype_info_panel/vbox/ability_title_label
@onready var info_ability_desc_label: Label = $archetype_info_panel/vbox/ability_desc_label

# Box B archetype cards and buttons (index 0..3 -> archetype ID 1..4)
@export var archetype_cards: Array[PanelContainer]
@export var archetype_buttons: Array[Button]

@export_group("Character Enhanced Portraits")
@export var default_icon: Texture2D
@export var tank_icon: Texture2D
@export var hacker_icon: Texture2D
@export var engineer_icon: Texture2D
@export var diplomat_icon: Texture2D

@export_group("Ability Sprite Icons")
@export var tank_ability_icon: Texture2D
@export var hacker_ability_icon: Texture2D
@export var engineer_ability_icon: Texture2D
@export var diplomat_ability_icon: Texture2D

# Index matches archetype ID (0 = unselected/qmark, 1 = Tank, 2 = Hacker, 3 = Engineer, 4 = Diplomat)
@onready var archetype_portraits: Array[Texture2D] = [
	default_icon,
	tank_icon,
	hacker_icon,
	engineer_icon,
	diplomat_icon
]

@onready var ability_icons: Array[Texture2D] = [
	tank_ability_icon,
	hacker_ability_icon,
	engineer_ability_icon,
	diplomat_ability_icon
]

# Box A player slots (1-4)
@onready var player_slots: Array[PanelContainer] = [
	$players/player1,
	$players/player2,
	$players/player3,
	$players/player4
]

var slot_icon_nodes: Array[TextureRect] = []
var slot_label_nodes: Array[Label] = []
var slot_styleboxes: Array[StyleBoxFlat] = []

var card_styleboxes: Array[StyleBoxFlat] = []
var card_icon_nodes: Array[TextureRect] = []
var card_badge_nodes: Array[PanelContainer] = []
var card_badge_labels: Array[Label] = []

var ready_style_disabled: StyleBoxFlat
var ready_style_ready: StyleBoxFlat
var ready_style_unready: StyleBoxFlat

var hovered_archetype_id: int = 0

func _ready() -> void:
	_setup_slot_references()
	_setup_card_references()
	_setup_ready_button_styles()

	# Display room code or connection status
	if multiplayer.is_server():
		code_label.text = "Lobby Code: " + NetworkManager.current_room_code
		start_button.visible = true
	else:
		code_label.text = "Connected to Host!"
		start_button.visible = false

	# Wire up Box B buttons (click + hover)
	for i in range(archetype_buttons.size()):
		var arche_id := i + 1
		var btn := archetype_buttons[i]
		btn.pressed.connect(_on_archetype_button_pressed.bind(arche_id))
		btn.mouse_entered.connect(_on_archetype_hovered.bind(arche_id))
		btn.mouse_exited.connect(_on_archetype_unhovered.bind(arche_id))
		btn.focus_entered.connect(_on_archetype_hovered.bind(arche_id))
		btn.focus_exited.connect(_on_archetype_unhovered.bind(arche_id))

	ready_button.pressed.connect(_on_ready_pressed)
	start_button.pressed.connect(_on_start_pressed)
	NetworkManager.player_list_updated.connect(_refresh_all)

	_refresh_all()

func _setup_slot_references() -> void:
	for slot in player_slots:
		var style := slot.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		slot.add_theme_stylebox_override("panel", style)
		slot_styleboxes.append(style)
		slot_icon_nodes.append(slot.get_node("vbox/icon") as TextureRect)
		slot_label_nodes.append(slot.get_node("vbox/label") as Label)

func _setup_card_references() -> void:
	for i in range(archetype_cards.size()):
		var card := archetype_cards[i]
		var style := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		card.add_theme_stylebox_override("panel", style)
		card_styleboxes.append(style)

		var icon_node := card.get_node("icon") as TextureRect
		if i < ability_icons.size() and ability_icons[i] != null:
			icon_node.texture = ability_icons[i]
		card_icon_nodes.append(icon_node)

		var badge := card.get_node("status_overlay/badge") as PanelContainer
		var badge_label := badge.get_node("Label") as Label
		card_badge_nodes.append(badge)
		card_badge_labels.append(badge_label)

func _setup_ready_button_styles() -> void:
	ready_style_disabled = _make_button_style(Color(0.14, 0.16, 0.2, 0.85), Color(0.4, 0.44, 0.5, 0.8))
	ready_style_ready = _make_button_style(Color(0.12, 0.48, 0.22, 0.94), COLOR_READY_BORDER)
	ready_style_unready = _make_button_style(Color(0.55, 0.14, 0.14, 0.94), COLOR_NOT_READY_BORDER)

func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	return sb

func _refresh_all() -> void:
	update_ui()
	update_menu_buttons()
	if hovered_archetype_id != 0:
		_update_info_panel(hovered_archetype_id)

func _on_ready_pressed() -> void:
	var local_id := multiplayer.get_unique_id()
	if not NetworkManager.players.has(local_id):
		return
	var local_info: Dictionary = NetworkManager.players[local_id]
	if local_info["archetype"] == 0:
		return

	var next_ready := not bool(local_info["ready"])
	NetworkManager.rpc_id(1, "set_player_ready", next_ready)

func _on_archetype_button_pressed(arche_id: int) -> void:
	NetworkManager.rpc_id(1, "select_archetype", arche_id)

func _on_start_pressed() -> void:
	if multiplayer.is_server():
		NetworkManager.rpc("start_game", 0)

func _on_archetype_hovered(arche_id: int) -> void:
	hovered_archetype_id = arche_id
	_update_info_panel(arche_id)
	update_menu_buttons()

func _on_archetype_unhovered(arche_id: int) -> void:
	if hovered_archetype_id == arche_id:
		hovered_archetype_id = 0
		info_panel.visible = false
		update_menu_buttons()

func _update_info_panel(arche_id: int) -> void:
	if not ARCHETYPE_INFO.has(arche_id):
		info_panel.visible = false
		return

	var data: Dictionary = ARCHETYPE_INFO[arche_id]
	info_name_label.text = data["name"]
	info_role_label.text = "• " + data["role"]
	info_desc_label.text = data["description"]
	info_ability_title_label.text = data["ability_title"]
	info_ability_desc_label.text = data["ability_desc"]

	var status_text := ""
	var status_color := Color(0.75, 0.85, 0.95, 1.0)
	var local_id := multiplayer.get_unique_id()
	if NetworkManager.players.has(local_id):
		if NetworkManager.players[local_id]["archetype"] == arche_id:
			status_text = "SELECTED"
			status_color = COLOR_SELECTED_BORDER
		else:
			for peer_id in NetworkManager.players:
				if peer_id != local_id and NetworkManager.players[peer_id]["archetype"] == arche_id:
					status_text = "TAKEN"
					status_color = COLOR_NOT_READY_BORDER
					break
	info_status_label.text = status_text
	info_status_label.add_theme_color_override("font_color", status_color)

	info_panel.visible = true

func update_menu_buttons() -> void:
	var local_id := multiplayer.get_unique_id()
	var has_local := NetworkManager.players.has(local_id)
	var my_archetype: int = NetworkManager.players[local_id]["archetype"] if has_local else 0
	var my_ready: bool = bool(NetworkManager.players[local_id]["ready"]) if has_local else false

	# Update Box C (Ready / Unready button)
	_update_ready_button(has_local, my_archetype, my_ready)

	# Update Box B (Archetype selection icons & exclusivity)
	for i in range(archetype_buttons.size()):
		var arche_id := i + 1
		var btn := archetype_buttons[i]
		var card_style := card_styleboxes[i]
		var icon_node := card_icon_nodes[i]
		var badge := card_badge_nodes[i]
		var badge_label := card_badge_labels[i]

		var is_mine := (has_local and my_archetype == arche_id)
		var taken_by_other := false
		if has_local:
			for peer_id in NetworkManager.players:
				if peer_id != local_id and NetworkManager.players[peer_id]["archetype"] == arche_id:
					taken_by_other = true
					break

		var is_hovered := (hovered_archetype_id == arche_id)

		if is_mine:
			btn.disabled = true
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
			icon_node.modulate = Color(1, 1, 1, 1)
			card_style.border_color = COLOR_SELECTED_BORDER
			card_style.border_width_left = 3
			card_style.border_width_top = 3
			card_style.border_width_right = 3
			card_style.border_width_bottom = 3
			badge.visible = true
			badge_label.text = "SELECTED"
			badge_label.add_theme_color_override("font_color", COLOR_SELECTED_BORDER)
		elif taken_by_other:
			btn.disabled = true
			btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
			icon_node.modulate = Color(0.42, 0.42, 0.46, 0.72)
			card_style.border_color = COLOR_TAKEN_BORDER
			card_style.border_width_left = 2
			card_style.border_width_top = 2
			card_style.border_width_right = 2
			card_style.border_width_bottom = 2
			badge.visible = true
			badge_label.text = "TAKEN"
			badge_label.add_theme_color_override("font_color", COLOR_NOT_READY_BORDER)
		else:
			btn.disabled = not has_local
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			icon_node.modulate = Color(1.08, 1.08, 1.08, 1) if is_hovered else Color(1, 1, 1, 1)
			card_style.border_color = COLOR_HOVER_BORDER if is_hovered else COLOR_DEFAULT_BORDER
			card_style.border_width_left = 3 if is_hovered else 2
			card_style.border_width_top = 3 if is_hovered else 2
			card_style.border_width_right = 3 if is_hovered else 2
			card_style.border_width_bottom = 3 if is_hovered else 2
			badge.visible = false

func _update_ready_button(has_local: bool, my_archetype: int, my_ready: bool) -> void:
	if not has_local or my_archetype == 0:
		ready_button.disabled = true
		ready_button.text = "SELECT ARCHETYPE"
		ready_button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		ready_button.add_theme_stylebox_override("disabled", ready_style_disabled)
		ready_button.add_theme_stylebox_override("normal", ready_style_disabled)
		ready_button.add_theme_color_override("font_disabled_color", Color(0.75, 0.8, 0.86, 0.9))
	elif my_ready:
		ready_button.disabled = false
		ready_button.text = "UNREADY"
		ready_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ready_button.add_theme_stylebox_override("normal", ready_style_unready)
		ready_button.add_theme_stylebox_override("hover", ready_style_unready)
		ready_button.add_theme_stylebox_override("pressed", ready_style_unready)
		ready_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	else:
		ready_button.disabled = false
		ready_button.text = "READY"
		ready_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ready_button.add_theme_stylebox_override("normal", ready_style_ready)
		ready_button.add_theme_stylebox_override("hover", ready_style_ready)
		ready_button.add_theme_stylebox_override("pressed", ready_style_ready)
		ready_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))

func update_ui() -> void:
	# 1. Reset and hide unoccupied player slots
	for i in range(player_slots.size()):
		player_slots[i].visible = false
		slot_styleboxes[i].border_color = COLOR_NOT_READY_BORDER
		slot_icon_nodes[i].texture = default_icon
		slot_label_nodes[i].text = ""

	# 2. Sort connected peer IDs for consistent slot order
	var peer_ids: Array = NetworkManager.players.keys()
	peer_ids.sort()
	var local_id := multiplayer.get_unique_id()

	# 3. Populate active player slots (1-4 players)
	for i in range(peer_ids.size()):
		if i >= player_slots.size():
			break

		var player_id: int = peer_ids[i]
		var player_info: Dictionary = NetworkManager.players[player_id]
		var arche_id: int = clampi(int(player_info["archetype"]), 0, archetype_portraits.size() - 1)
		var is_ready: bool = bool(player_info["ready"])

		player_slots[i].visible = true
		slot_icon_nodes[i].texture = archetype_portraits[arche_id]
		slot_styleboxes[i].border_color = COLOR_READY_BORDER if is_ready else COLOR_NOT_READY_BORDER

		var tag := "HOST" if player_id == 1 else "P%d" % (i + 1)
		if player_id == local_id and player_id != 1:
			tag += " (YOU)"
		if arche_id > 0 and ARCHETYPE_INFO.has(arche_id):
			slot_label_nodes[i].text = tag + " · " + ARCHETYPE_INFO[arche_id]["name"]
		else:
			slot_label_nodes[i].text = tag

	# 4. Enable Start Game button on host only when all connected players have picked and readied up
	if multiplayer.is_server():
		check_all_ready()

func check_all_ready() -> void:
	if NetworkManager.players.is_empty():
		start_button.disabled = true
		return

	var all_ready := true
	for player_id in NetworkManager.players:
		var info: Dictionary = NetworkManager.players[player_id]
		if not bool(info["ready"]) or int(info["archetype"]) == 0:
			all_ready = false
			break

	start_button.disabled = not all_ready
