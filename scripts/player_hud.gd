extends CanvasLayer

@export var sprite_sheet: Texture2D
var atlas_texture: AtlasTexture

@export_group("Ability Icons")
@export var tank_icon: Texture2D
@export var hacker_icon: Texture2D
@export var engineer_icon: Texture2D
@export var diplomat_icon: Texture2D

@onready var cooldown_arc: Control = $cooldown_arc
@onready var primary_ability_icon = $primary_ability_icon
@onready var player = get_parent()
var player_type = null

const FRAME_COUNT = 11
const FRAME_SIZE = Vector2(220, 125)
const FRAME_STRIDE = 250
const MARGIN = Vector2(20, 20)

const ARC_START = 120.0   # degrees, bottom-left
const ARC_END = 240.0     # degrees, top-left
const ARC_GAP = 5.0       # degrees between Engineer sections
const ARC_WIDTH = 8.0
const ARC_BG = Color(0.2, 0.2, 0.22)
const ARC_FILL = Color(0.2, 0.55, 1.0)

func _ready():
	if not player.is_multiplayer_authority():
		queue_free()
		return
	
	$overlay.offset_left -= 10
	$overlay.offset_right += 40
	atlas_texture = AtlasTexture.new()
	atlas_texture.atlas = sprite_sheet
	$overlay.texture = atlas_texture
	update_hud(100)
	
	for type in ["Tank", "Hacker", "Engineer", "Diplomat"]:
		if player.is_in_group(type):
			player_type = type
			break
	
	cooldown_arc.draw.connect(_draw_cooldown)
	player.health_changed.connect(update_health)
	
	set_ability_icon()

func _process(_delta: float):
	cooldown_arc.queue_redraw()

func get_cooldown_value() -> float:
	match player_type:
		"Tank":
			if not player.attack_available:
				return player.attack_cooldown_timer / player.attack_cooldown
		"Hacker":
			if not player.stun_ability_available:
				return player.stun_ability_cooldown_timer / player.stun_ability_cooldown
		"Engineer":
			if player.heals < player.max_heals:
				return player.heals + player.heal_ability_cooldown_timer / player.heal_ability_cooldown
			return player.max_heals
		"Diplomat":
			if not player.divert_available:
				return player.divert_ability_cooldown_timer / player.divert_ability_cooldown
	return 1.0

func set_ability_icon():
	match player_type:
		"Tank":
			primary_ability_icon.texture = tank_icon
		"Hacker":
			primary_ability_icon.texture = hacker_icon
		"Engineer":
			primary_ability_icon.texture = engineer_icon
		"Diplomat":
			primary_ability_icon.texture = diplomat_icon

func _draw_cooldown() -> void:
	var sections = 1
	if player_type == "Engineer":
		sections = player.max_heals
	var value = get_cooldown_value()
	
	var rect = primary_ability_icon.get_global_rect()
	var center = rect.get_center()
	var radius = maxf(rect.size.x, rect.size.y) * 0.72
	
	if value >= 1:
		primary_ability_icon.modulate = Color.WHITE
	else:
		primary_ability_icon.modulate = Color(0.4, 0.4, 0.4)
	
	var gap = 0.0
	if sections > 1:
		gap = ARC_GAP
	var length = (ARC_END - ARC_START - gap * (sections - 1)) / sections
	
	for i in sections:
		var from = deg_to_rad(ARC_START + i * (length + gap))
		var to = from + deg_to_rad(length)
		cooldown_arc.draw_arc(center, radius, from, to, 32, ARC_BG, ARC_WIDTH, true)
		var fill = clampf(value - i, 0.0, 1.0)
		if fill > 0.0:
			cooldown_arc.draw_arc(center, radius, from, lerpf(from, to, fill), 32, ARC_FILL, ARC_WIDTH, true)

func update_health():
	update_hud(player.health)

func update_hud(health: int):
	var frame = clampi(ceili(health / 10.0), 0, FRAME_COUNT - 1)
	atlas_texture.region = Rect2(MARGIN + Vector2(frame * FRAME_STRIDE, 0), FRAME_SIZE)
