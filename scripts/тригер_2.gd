extends Node

@export var player: CharacterBody3D
@export var world_env: WorldEnvironment

@export var audio_player: Node

@export var node_to_delete: Node

@export var node_to_show: Node3D

@export var min_x: float = 37.0
@export var max_y: float = -16.9
@export var target_yaw: float = -89.8   
@export var angle_tolerance: float = 25.0 

@export var force_trigger_y: float = -21.0

@export var fade_duration: float = 1.5
@export var hide_offset_y: float = -100.0

var is_triggered: bool = false
var original_position: Vector3

func _ready() -> void:
	if is_instance_valid(node_to_show):
		original_position = node_to_show.global_position
		node_to_show.global_position.y += hide_offset_y

func _physics_process(_delta: float) -> void:
	if is_triggered or not player:
		return

	var pos := player.global_position

	if pos.y <= force_trigger_y:
		is_triggered = true
		_activate_and_destroy()
		return

	if pos.x > min_x and pos.y <= max_y:
		var head := player.get_node_or_null("Head")
		var current_yaw: float = head.global_rotation_degrees.y if head else player.global_rotation_degrees.y
		var angle_diff := absf(wrapf(current_yaw - target_yaw, -180.0, 180.0))

		if angle_diff <= angle_tolerance:
			is_triggered = true
			_activate_and_destroy()

func _activate_and_destroy() -> void:
	# Находим и полностью удаляем звуки шагов внутри игрока (где бы они ни лежали)
	if is_instance_valid(player):
		# Создаём заглушённую аудиошину, чтобы скрипт игрока не мог перебить громкость
		var mute_bus_idx := AudioServer.get_bus_index("MutedFootsteps")
		if mute_bus_idx == -1:
			AudioServer.add_bus()
			mute_bus_idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(mute_bus_idx, "MutedFootsteps")
			AudioServer.set_bus_mute(mute_bus_idx, true)

		for sfx_name in ["left_foot", "right_foot"]:
			var sfx := player.find_child(sfx_name, true, false)
			if is_instance_valid(sfx):
				if sfx.has_method("stop"):
					sfx.stop()
				if "bus" in sfx:
					sfx.bus = &"MutedFootsteps"


	if is_instance_valid(node_to_delete):
		node_to_delete.queue_free()

	if is_instance_valid(node_to_show):
		node_to_show.global_position = original_position

	var has_fog := is_instance_valid(world_env) and world_env.environment != null
	var has_audio := is_instance_valid(audio_player) and "volume_db" in audio_player

	if has_fog or has_audio:
		var tween := create_tween()
		
		if has_fog:
			tween.tween_property(world_env.environment, "fog_density", 0.0, fade_duration)
			
		if has_audio:
			tween.parallel().tween_property(audio_player, "volume_db", -80.0, fade_duration)
			tween.finished.connect(audio_player.stop)
			
		tween.finished.connect(queue_free)
	else:
		queue_free()
