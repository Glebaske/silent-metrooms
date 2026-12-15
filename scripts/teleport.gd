extends Marker3D

@export var player: CharacterBody3D
@export var max_distance: float = 30.0
@export var margin: float = 1.5

func _physics_process(_delta: float) -> void:
	if not player:
		return

	if player.global_position.y < 0.0:
		return

	var offset_x := player.global_position.x - global_position.x
	var offset_z := player.global_position.z - global_position.z
	var teleported := false

	if abs(offset_x) > max_distance:
		offset_x = -sign(offset_x) * (max_distance - margin)
		teleported = true

	if abs(offset_z) > max_distance:
		offset_z = -sign(offset_z) * (max_distance - margin)
		teleported = true

	if teleported:
		player.global_position = Vector3(
			global_position.x + offset_x,
			player.global_position.y,
			global_position.z + offset_z
		)
