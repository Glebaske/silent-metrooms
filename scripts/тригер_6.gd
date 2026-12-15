extends Node

@export var player: CharacterBody3D

# Перетащите сюда AnimationPlayer той ноды, у которой нужно запустить анимацию
@export var animation_player: AnimationPlayer
# Точное название анимации из AnimationPlayer
@export var animation_name: StringName = &"new_animation"

# Условия срабатывания
@export var min_z: float = 50.0
@export var max_y: float = -25.0           # Защита, чтобы Z < 50 не сработало на верхнем этаже
@export var target_yaw: float = 180.2      # -3.294545 радиан в градусах
@export var angle_tolerance: float = 25.0  # Допуск угла взгляда (±25 градусов)
@export var required_look_time: float = 2.0 # Сколько секунд нужно смотреть в эту сторону

var player_head: Node3D
var target_node: Node3D
var look_timer: float = 0.0

func _ready() -> void:
	if is_instance_valid(player):
		player_head = player.get_node_or_null("Head")

	# Автоматически находим 3D-ноду, которой принадлежит AnimationPlayer
	if is_instance_valid(animation_player):
		target_node = animation_player.get_parent() as Node3D

	# Ждём 2 кадра, чтобы предыдущие триггеры успели скрыть эту ноду на старте
	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(target_node):
		return

	# Обязательное условие: сама нода с анимацией должна быть видимой
	if not target_node.is_visible_in_tree():
		look_timer = 0.0
		return

	var pos := player.global_position

	# 1. Первое условие (ИЛИ): координата Z < 50 (и игрок находится внизу на высоте <= -25)
	if pos.z < min_z and pos.y <= max_y:
		_trigger_animation()
		return

	# 2. Второе условие (ИЛИ): игрок смотрит по направлению ~180.2° больше 2 секунд
	var current_yaw: float = player_head.global_rotation_degrees.y if player_head else player.global_rotation_degrees.y
	var angle_diff := absf(wrapf(current_yaw - target_yaw, -180.0, 180.0))

	if angle_diff <= angle_tolerance:
		look_timer += delta
		if look_timer >= required_look_time:
			_trigger_animation()
	else:
		# Если игрок отвернулся раньше времени — сбрасываем таймер
		look_timer = 0.0

func _trigger_animation() -> void:
	if is_instance_valid(animation_player) and animation_player.has_animation(animation_name):
		animation_player.play(animation_name)
		$"../../2/whoishe/WhoIsHE/AnimationPlayer".play("run")

	queue_free()
