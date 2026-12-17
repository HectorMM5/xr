extends Control

@onready var file_dialog: FileDialog = $FileDialog

var display_scene = preload("res://Display.tscn")


func _ready():
	file_dialog.file_selected.connect(_on_file_selected)


func _on_live_pressed():
	var display = display_scene.instantiate()

	display.input_mode = display.InputMode.LIVE

	open_display.call_deferred(display)


func _on_file_pressed():
	file_dialog.popup_centered_ratio(0.7)


func _on_file_selected(path: String):
	var display = display_scene.instantiate()

	display.input_mode = display.InputMode.FILE
	display.file_path = path

	open_display.call_deferred(display)


func open_display(display: Node):
	var tree = get_tree()
	var previous_scene = tree.current_scene

	tree.root.remove_child(previous_scene)
	tree.root.add_child(display)
	tree.current_scene = display

	previous_scene.queue_free()
