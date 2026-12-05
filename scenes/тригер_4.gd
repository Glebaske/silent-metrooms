extends Node

@export var player: CharacterBody3D

@export var condition_visible_node: Node3D

@export var node_to_delete_1: Node
@export var node_to_delete_2: Node
@export var node_to_delete_3: Node

@export var node_to_enable: Node3D

@export var target_yaw: float = 180.0
@export var angle_tolerance: float = 1.0

var player_head: Node3D

func _ready() -> void:
	if is_instance_valid(node_to_enable):
		node_to_enable.visible = false
		node_to_enable.process_mode = Node.PROCESS_MODE_DISABLED

	if is_instance_valid(player):
		player_head = player.get_node_or_null("Head")

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(condition_visible_node):
		return

	if not condition_visible_node.is_visible_in_tree():
		return

	var current_yaw: float = player_head.global_rotation_degrees.y if player_head else player.global_rotation_degrees.y
	var angle_diff := absf(wrapf(current_yaw - target_yaw, -180.0, 180.0))

	if angle_diff <= angle_tolerance:
		_activate_and_destroy()

func _activate_and_destroy() -> void:
	for node in [node_to_delete_1, node_to_delete_2, node_to_delete_3]:
		if is_instance_valid(node):
			node.queue_free()

	if is_instance_valid(node_to_enable):
		node_to_enable.visible = true
		node_to_enable.process_mode = Node.PROCESS_MODE_INHERIT

	queue_free()
