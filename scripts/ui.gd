extends Control

func _on_server_pressed() -> void:
	HighLevelNetworkHandler.start_server()
	$VBoxContainer/quit.visible = true

func _on_client_pressed() -> void:
	HighLevelNetworkHandler.start_client()
	$VBoxContainer/quit.visible = true

func _on_quit_pressed() -> void:
	multiplayer.multiplayer_peer.close()
	print("client quit")
	self.queue_free()
