extends Node

var stun_wave_scene = preload("res://scenes/player_ability_scenes/stun_wave.tscn")

@rpc("any_peer", "call_remote", "reliable")
func request_stun_wave():
	if not multiplayer.is_server():
		return
		
	var sender_id = multiplayer.get_remote_sender_id()
	
	var hacker = get_tree().get_first_node_in_group("Hacker")
	if hacker == null:
		print("didnt find hacker")
		return
	
	if hacker.get_multiplayer_authority() != sender_id:
		return
	
	spawn_stun_wave.rpc(hacker)

@rpc("any_peer", "call_local", "reliable")
func spawn_stun_wave(pos: Vector2, stun_time: int):
	print("spawning wave")
	var wave = stun_wave_scene.instantiate()
	wave.stun_time = stun_time
	wave.global_position = pos
	get_tree().current_scene.add_child(wave)
