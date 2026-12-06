extends CharacterBody3D
const DASH_REGAIN_WAV = preload("res://sounds/sfx/dash_regain.wav")
const DASH_UNAVAILABLE_WAV = preload("res://sounds/sfx/dash_unavailable.wav")
const LAND_1_WAV = preload("res://sounds/sfx/land_1.wav")
const LAND_2_WAV = preload("res://sounds/sfx/land_2.wav")
const STEP_SNOW_1_MP3 = preload("res://sounds/sfx/step_snow_1.mp3")
const STEP_SNOW_2_MP3 = preload("res://sounds/sfx/step_snow_2.mp3")
const STEP_SNOW_3_MP3 = preload("res://sounds/sfx/step_snow_3.mp3")
const SNOW_STEPS = [STEP_SNOW_1_MP3, STEP_SNOW_2_MP3, STEP_SNOW_3_MP3]

var speed
const WALK_SPEED = 5.0
const SPRINT_SPEED = 7.0
const JUMP_VELOCITY = 7.5
@export var mouse_sensitivity: float = 0.0025
@export var dash_strength: float = 20.0
@export var wall_dash_jump_force: float = 0.7
var mouse_sensitivity_setting: float = mouse_sensitivity
const BOB_FREQ = 2.8 # частота покачивания камеры (настр. 2.8)
const BOB_AMP = 0.07 # сила покачивания камеры    (настр. 0.07)

const BASE_FOV = 80.0
const FOV_CHANGE = 2.5
const GRAVITY = 25
var t_bob = 0.0
var is_dash_ready = true
var is_airborn = false
var wall_detach_timer: float = 0.0
var step_distance: float = 0.0
var is_left_step: bool = true
const STEP_INTERVAL: float = 2.2

@onready var head = $Head
@onready var camera = $Head/Camera3D
@onready var arm_left_raycast = $Head/RayCastLeft
@onready var arm_right_raycast = $Head/RayCastRight

@onready var dash_sfx = $dash_sfx
@onready var misc_dash_sfx = $misc_dash_sfx
@onready var left_foot = $left_foot
@onready var right_foot = $right_foot


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		head.rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(100))

	if event.is_action_pressed("toggle_mouse_capture"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			mouse_sensitivity = 0
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			mouse_sensitivity = mouse_sensitivity_setting

func _physics_process(delta: float) -> void:
	if wall_detach_timer > 0.0:
		wall_detach_timer -= delta
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED
	else:
		speed = WALK_SPEED

	#if Input.is_action_just_pressed("dash_back"):
		#velocity.x = (camera.global_transform.basis.z.normalized()).x * dash_strength / 2
		#velocity.z = (camera.global_transform.basis.z.normalized()).z * dash_strength / 2
		#velocity.y = (camera.global_transform.basis.z.normalized()).y * dash_strength / 6

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if is_airborn:
			is_airborn = false
			left_foot.stream = LAND_1_WAV
			right_foot.stream = LAND_2_WAV
			left_foot.play()
			var random_delay = randf_range(0.04, 0.08)
			await get_tree().create_timer(random_delay).timeout
			right_foot.play()

		if not is_dash_ready:
			misc_dash_sfx.stream = DASH_REGAIN_WAV
			misc_dash_sfx.play()
			is_dash_ready = true

		if direction:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 12.0) # множитель дельты здесь ускорение
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 12.0) # ходьбы персонажа, я настроил, не тыкать
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 10.0) # множитель дельты тут остановка
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 10.0) # на земле, я помог, не тыкать
			
		var horizontal_speed = Vector2(velocity.x, velocity.z).length()
		if horizontal_speed > 0.5:
			step_distance += horizontal_speed * delta
			if step_distance >= STEP_INTERVAL:
				step_distance = 0.0
				_play_footstep()
		else:
			step_distance = STEP_INTERVAL * 0.8 # Almost ready so the first step plays quickly when starting to walk
	else:
		is_airborn = true
		if (arm_left_raycast.is_colliding() || arm_right_raycast.is_colliding()) and wall_detach_timer <= 0.0:
			if Input.is_action_just_pressed("dash_fwds"):
				if is_dash_ready:
					dash_sfx.play()

					# 1. Get the perpendicular direction pushing away from the wall
					var wall_normal = Vector3.ZERO
					if arm_left_raycast.is_colliding():
						wall_normal = arm_left_raycast.get_collision_normal()
					elif arm_right_raycast.is_colliding():
						wall_normal = arm_right_raycast.get_collision_normal()
					wall_normal.y = 0.0
					wall_normal = wall_normal.normalized()

					# 2. Get the player's current horizontal movement direction
					var move_dir = Vector3(velocity.x, 0.0, velocity.z)

					# Fallback to facing direction if the player is standing still
					if move_dir.length_squared() < 0.01:
						move_dir = -head.global_transform.basis.z
						move_dir.y = 0.0
					move_dir = move_dir.normalized()

					# 3. Combine and normalize to get the exact halfway (45-degree) vector
					var dash_dir = (wall_normal + move_dir).normalized()

					# 4. Apply dash velocity
					velocity.x = dash_dir.x * dash_strength
					velocity.z = dash_dir.z * dash_strength
					velocity.y = max(velocity.y, 0.0) + wall_dash_jump_force

					is_dash_ready = false
					wall_detach_timer = 0.25
				else:
					misc_dash_sfx.stream = DASH_UNAVAILABLE_WAV
					misc_dash_sfx.play()

			# Wall-run physics (now properly runs continuously while touching a wall)
			if wall_detach_timer <= 0.0:
				velocity.x = lerp(velocity.x, direction.x * speed * 2.75, delta * 1.0)
				velocity.z = lerp(velocity.z, direction.z * speed * 2.75, delta * 1.0)
				if velocity.y > 0:
					velocity.y = move_toward(velocity.y, -direction.y * speed, delta * 7)
				else:
					velocity.y = move_toward(velocity.y, direction.y * speed, delta * 2.5)
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 2.5)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 2.5)
			velocity.y -= GRAVITY * delta

	# покачивание
	var on_wall = (arm_left_raycast.is_colliding() or arm_right_raycast.is_colliding()) and wall_detach_timer <= 0.0
	t_bob += delta * velocity.length() * float(is_on_floor() or on_wall)
	camera.transform.origin = _headbob(t_bob)

	var velocity_clamped = clamp(velocity.length(), 0.5, SPRINT_SPEED * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)

	move_and_slide()

func _headbob(time) -> Vector3:
	var pos = Vector3.ZERO
	pos.y = sin(time * BOB_FREQ) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2) * BOB_AMP
	return pos
	
func _play_footstep() -> void:
	var active_foot = left_foot if is_left_step else right_foot
	active_foot.stream = SNOW_STEPS.pick_random()
	active_foot.volume_db = -10.0 # Softer for regular walking/sprinting steps
	active_foot.pitch_scale = randf_range(0.92, 1.08)
	active_foot.play()
	is_left_step = !is_left_step
