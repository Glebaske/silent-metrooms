extends Node3D

func _physics_process(delta: float) -> void:
	var bounce = 1.0 * abs(sin(Time.get_ticks_msec()*0.01))*1
	var height = 1.0 + bounce
	var widht = 2.0 - bounce
	scale = Vector3(widht,height,widht)
	rotate_y(0.1)
