extends Control

@export_file("*.tscn") var game_scene_path: String = "res://scenes/level.tscn"

@onready var start_button: Button = $"VBoxContainer/Старт"
@onready var quit_button: Button = $"VBoxContainer/Выход"

func _ready() -> void:
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_start_pressed() -> void:
	if game_scene_path != "":
		get_tree().change_scene_to_file(game_scene_path)

func _on_quit_pressed() -> void:
	get_tree().quit()
