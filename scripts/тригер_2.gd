extends Node

@export var player: CharacterBody3D
@export var world_env: WorldEnvironment

@export var audio_player: Node

@export var node_to_delete: Node
@export var node_to_delete2: Node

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
	if is_instance_valid(player):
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
	var has_particles := is_instance_valid(node_to_delete2)

	if has_fog or has_audio or has_particles:
		var tween := create_tween().set_parallel(true)
		
		if has_fog:
			tween.tween_property(world_env.environment, "fog_density", 0.0, fade_duration)
			
		if has_audio:
			tween.tween_property(audio_player, "volume_db", -80.0, fade_duration)
			tween.finished.connect(audio_player.stop)

		if has_particles:
			var faded := false
			
			# Если это GPUParticles3D или CPUParticles3D с назначенным мешем и материалом
			if node_to_delete2 is GeometryInstance3D and "draw_pass_1" in node_to_delete2:
				var mesh: Mesh = node_to_delete2.draw_pass_1
				if mesh and mesh.get_surface_count() > 0:
					var mat := mesh.surface_get_material(0)
					if mat is BaseMaterial3D:
						# Дублируем материал, чтобы не поменять прозрачность у других таких же частиц
						var unique_mat := mat.duplicate() as BaseMaterial3D
						node_to_delete2.material_override = unique_mat
						tween.tween_property(unique_mat, "albedo_color:a", 0.0, fade_duration)
						faded = true
			
			# Запасной вариант, если передан обычный 3D-меш или 2D-нода
			if not faded:
				if "transparency" in node_to_delete2:
					tween.tween_property(node_to_delete2, "transparency", 1.0, fade_duration)
				elif "modulate" in node_to_delete2:
					tween.tween_property(node_to_delete2, "modulate:a", 0.0, fade_duration)
				
			tween.finished.connect(node_to_delete2.queue_free)

			
		tween.finished.connect(queue_free)
	else:
		queue_free()
