extends Node

@export var player: CharacterBody3D
@export var animation_player: AnimationPlayer
@export var animation_name: StringName = &"new_animation"

# Путь к сцене главного меню
@export_file("*.tscn") var main_menu_path: String = "res://scenes/main_menu.tscn"

# Условия срабатывания (по координатам со скриншота: X = 150.17, Y = -32.99)
@export var min_x: float = 150.0
@export var target_y: float = -33.0
@export var y_tolerance: float = 2.0  # Допуск по высоте (±2 метра, т.е. от -35 до -31)
@export var return_delay: float = 15.0

var is_triggered: bool = false

func _physics_process(_delta: float) -> void:
	if is_triggered or not is_instance_valid(player):
		return

	var pos := player.global_position

	# Проверяем: X > 150.0 и высота примерно -33.0 (Z и поворот не учитываются)
	if pos.x > min_x and absf(pos.y - target_y) <= y_tolerance:
		is_triggered = true
		_start_ending()

func _start_ending() -> void:
	# 1. Выключаем управление и видимость игрока
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	player.visible = false

	# 2. Запускаем анимацию концовки
	if is_instance_valid(animation_player) and animation_player.has_animation(animation_name):
		animation_player.play(animation_name)

	# 3. Ждём 15 секунд и выходим в главное меню
	await get_tree().create_timer(return_delay).timeout
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if main_menu_path != "":
		get_tree().change_scene_to_file(main_menu_path)
