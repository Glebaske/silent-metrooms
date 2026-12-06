extends Node

@export var player: CharacterBody3D

@export var condition_visible_node: Node3D

# Две ноды, которые нужно выключить и скрыть при срабатывании
@export var node_to_disable_1: Node3D
@export var node_to_disable_2: Node3D

@export var min_z: float = 53.64         
@export var max_y: float = -25.9          
@export var target_yaw: float = 180.0   
@export var angle_tolerance: float = 12.0 

var player_head: Node3D

func _ready() -> void:
	# На старте убеждаемся, что обе ноды включены и видны
	_set_node_active(node_to_disable_1, false)
	_set_node_active(node_to_disable_2, false)

	if is_instance_valid(player):
		player_head = player.get_node_or_null("Head")

	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	set_physics_process(true)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(condition_visible_node):
		return

	if not condition_visible_node.is_visible_in_tree():
		return

	var pos := player.global_position

	if pos.z > min_z and pos.y <= max_y:
		var current_yaw: float = player_head.global_rotation_degrees.y if player_head else player.global_rotation_degrees.y
		var angle_diff := absf(wrapf(current_yaw - target_yaw, -180.0, 180.0))

		if angle_diff <= angle_tolerance:
			_activate_and_destroy()

func _activate_and_destroy() -> void:
	# При срабатывании выключаем и скрываем обе ноды
	_set_node_active(node_to_disable_1, false)
	_set_node_active(node_to_disable_2, false)

	queue_free()

func _set_node_active(target: Node3D, state: bool) -> void:
	if not is_instance_valid(target):
		return
	target.visible = state
	target.process_mode = Node.PROCESS_MODE_INHERIT if state else Node.PROCESS_MODE_DISABLED
