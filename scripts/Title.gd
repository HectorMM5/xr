extends Control


func _on_live_pressed():
	print("Live capture pressed")
	get_tree().change_scene_to_file("res://Display.tscn")
	


func _on_file_pressed() -> void:
	print("File pressed")
	get_tree().change_scene_to_file("res://Display.tscn")


func _input(event):
	if event is InputEventMouseButton and event.pressed:
		print("Mouse click detected")
		print("Hovered node: ", get_viewport().gui_get_hovered_control())
