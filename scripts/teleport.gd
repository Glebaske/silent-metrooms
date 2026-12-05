extends Marker3D

@export var player: CharacterBody3D
@export var max_distance: float = 30.0
@export var margin: float = 1.5

func _physics_process(_delta: float) -> void:
	if not player:
		return

	if player.global_position.y < 0.0:
		return

	var offset := Vector2(
		player.global_position.x - global_position.x,
		player.global_position.z - global_position.z
	)

	var current_dist := offset.length()

	if current_dist > max_distance:
		var direction := offset.normalized()
		var new_offset := -direction * (max_distance - margin)

		player.global_position = Vector3(
			global_position.x + new_offset.x,
			player.global_position.y,
			global_position.z + new_offset.y
		)
