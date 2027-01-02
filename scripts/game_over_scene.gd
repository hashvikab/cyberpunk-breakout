# game over scene
extends CanvasLayer

@onready var death_message = $death_message
@onready var play_again_button = $play_again_button

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	play_again_button.visible = multiplayer.is_server()

func set_dead_player(player_type: String):
	death_message.text = player_type + " Died"

func _on_play_again_button_pressed() -> void:
	play_again_button.disabled = true
	NetworkManager.load_level(NetworkManager.current_level)
