extends Control

func _on_server_pressed() -> void:
	NetworkManager.create_lobby()

func _on_client_pressed() -> void:
	NetworkManager.join_lobby($VBoxContainer/HBoxContainer/LineEdit.text)
