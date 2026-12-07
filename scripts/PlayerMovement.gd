extends CharacterBody3D

const DASH_REGAIN_WAV = preload("res://sounds/sfx/dash_regain.wav")
const DASH_UNAVAILABLE_WAV = preload("res://sounds/sfx/dash_unavailable.wav")
const LAND_1_WAV = preload("res://sounds/sfx/land_1.wav")
const LAND_2_WAV = preload("res://sounds/sfx/land_2.wav")
const STEP_SNOW_1_MP3 = preload("res://sounds/sfx/step_snow_1.mp3")
const STEP_SNOW_2_MP3 = preload("res://sounds/sfx/step_snow_2.mp3")
const STEP_SNOW_3_MP3 = preload("res://sounds/sfx/step_snow_3.mp3")
const SNOW_STEPS = [STEP_SNOW_1_MP3, STEP_SNOW_2_MP3, STEP_SNOW_3_MP3]

# Базовые скорости
const WALK_SPEED = 5.5
const SPRINT_SPEED = 8.0
const JUMP_VELOCITY = 7.8
const GRAVITY = 24.0

# Настройки воллрана и отпрыга от стены (Walljump)
@export var mouse_sensitivity: float = 0.0025
@export var wall_jump_push: float = 11.0     # Сила отталкивания перпендикулярно от стены
@export var wall_jump_forward: float = 6.5   # Импульс вперёд при отпрыге от стены
@export var wall_jump_up: float = 7.5        # Подброс вверх при отпрыге от стены
@export var wall_gravity: float = 5.5        # Гравитация на стене (плавное сползание)
@export var wall_min_speed: float = 3.5      # Минимальная скорость для бега по стене
@export var max_wallrun_time: float = 1.6    # Максимум секунд на одной стене

const BOB_FREQ = 2.8
const BOB_AMP = 0.07
const BASE_FOV = 80.0
const FOV_CHANGE = 2.2
const STEP_INTERVAL: float = 2.2

var speed: float = WALK_SPEED
var mouse_sensitivity_setting: float = mouse_sensitivity
var t_bob: float = 0.0
var is_airborn: bool = false
var pitch: float = 0.0 # Храним вертикальный угол камеры отдельно, чтобы никогда не переворачивалась

# Таймеры для плавного воллрана и отпрыга
var wall_detach_timer: float = 0.0
var current_wallrun_time: float = 0.0
var step_distance: float = 0.0
var is_left_step: bool = true

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var arm_left_raycast: RayCast3D = $Head/RayCastLeft
@onready var arm_right_raycast: RayCast3D = $Head/RayCastRight

@onready var dash_sfx: AudioStreamPlayer = $dash_sfx
@onready var misc_dash_sfx: AudioStreamPlayer = $misc_dash_sfx
@onready var left_foot: AudioStreamPlayer = $left_foot
@onready var right_foot: AudioStreamPlayer = $right_foot

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	pitch = camera.rotation.x

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Поворот влево-вправо
		head.rotate_y(-event.relative.x * mouse_sensitivity)
		
		# Жёсткое ограничение угла вверх/вниз от -89° до +89° без возможности переворота
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-89.0), deg_to_rad(89.0))
		camera.rotation.x = pitch

	if event.is_action_pressed("toggle_mouse_capture"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			mouse_sensitivity = 0.0
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			mouse_sensitivity = mouse_sensitivity_setting

func _physics_process(delta: float) -> void:
	if wall_detach_timer > 0.0:
		wall_detach_timer -= delta

	speed = SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED

	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (head.transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()

	# --- 1. НА ЗЕМЛЕ ---
	if is_on_floor():
		current_wallrun_time = 0.0

		if is_airborn:
			is_airborn = false
			_play_landing_sound()

		# Прыжок с земли
		if Input.is_action_just_pressed("ui_accept"):
			velocity.y = JUMP_VELOCITY

		# Разгон и торможение на земле
		var accel := 12.0 if direction != Vector3.ZERO else 10.0
		velocity.x = lerp(velocity.x, direction.x * speed, delta * accel)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * accel)

		# Звуки шагов
		if horizontal_speed > 0.5:
			step_distance += horizontal_speed * delta
			if step_distance >= STEP_INTERVAL:
				step_distance = 0.0
				_play_footstep()
		else:
			step_distance = STEP_INTERVAL * 0.8

	# --- 2. В ВОЗДУХЕ И НА СТЕНЕ ---
	else:
		is_airborn = true

		var touching_wall := is_on_wall() and (arm_left_raycast.is_colliding() or arm_right_raycast.is_colliding())
		var can_wallrun := (
			touching_wall
			and wall_detach_timer <= 0.0
			and horizontal_speed >= wall_min_speed
			and current_wallrun_time < max_wallrun_time
			and input_dir.y < 0.2
		)

		if can_wallrun:
			current_wallrun_time += delta

			# Получаем нормаль стены
			var wall_normal := get_wall_normal()
			if wall_normal == Vector3.ZERO:
				wall_normal = arm_left_raycast.get_collision_normal() if arm_left_raycast.is_colliding() else arm_right_raycast.get_collision_normal()
			wall_normal.y = 0.0
			wall_normal = wall_normal.normalized()

			# Направление вдоль стены
			var forward := -head.global_transform.basis.z
			forward.y = 0.0
			forward = forward.normalized()
			var along_wall := (forward - wall_normal * forward.dot(wall_normal)).normalized()

			# Движение вдоль стены (с явным типом Vector3)
			var target_wall_vel: Vector3 = along_wall * maxf(horizontal_speed, SPRINT_SPEED) - wall_normal * 1.5
			velocity.x = lerp(velocity.x, target_wall_vel.x, delta * 10.0)
			velocity.z = lerp(velocity.z, target_wall_vel.z, delta * 10.0)

			# Плавное сползание вниз
			if velocity.y > 0.0:
				velocity.y -= GRAVITY * 0.75 * delta
			else:
				velocity.y = move_toward(velocity.y, -4.5, wall_gravity * delta)

			# Только отпрыг от стены (Walljump) на Пробел или dash_fwds
			if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("dash_fwds"):
				dash_sfx.play()
				velocity.x = wall_normal.x * wall_jump_push + forward.x * wall_jump_forward
				velocity.z = wall_normal.z * wall_jump_push + forward.z * wall_jump_forward
				velocity.y = wall_jump_up
				wall_detach_timer = 0.25
				can_wallrun = false

		# --- ОБЫЧНЫЙ ПОЛЁТ В ВОЗДУХЕ (БЕЗ РЫВКОВ) ---
		else:
			velocity.y -= GRAVITY * delta

			var air_control := 5.5 if direction != Vector3.ZERO else 1.5
			velocity.x = lerp(velocity.x, direction.x * speed, delta * air_control)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * air_control)

	# --- 3. ПОКАЧИВАНИЕ, НАКЛОН НА СТЕНЕ И FOV ---
	var active_wallrun := (
		not is_on_floor()
		and is_on_wall()
		and (arm_left_raycast.is_colliding() or arm_right_raycast.is_colliding())
		and wall_detach_timer <= 0.0
		and horizontal_speed >= wall_min_speed
		and current_wallrun_time < max_wallrun_time
	)

	# Наклоняем именно head.rotation.z, чтобы не сбивать вертикальный угол camera.rotation.x
	var target_tilt := 0.0
	if active_wallrun:
		if arm_left_raycast.is_colliding():
			target_tilt = deg_to_rad(-12.0)
		elif arm_right_raycast.is_colliding():
			target_tilt = deg_to_rad(12.0)
	head.rotation.z = lerp(head.rotation.z, target_tilt, delta * 10.0)

	# Покачивание головы
	t_bob += delta * horizontal_speed * float(is_on_floor() or active_wallrun)
	camera.transform.origin = _headbob(t_bob)

	# Динамический FOV от скорости
	var velocity_clamped := clampf(horizontal_speed, 0.5, SPRINT_SPEED * 2.0)
	var target_fov := BASE_FOV + FOV_CHANGE * (velocity_clamped - WALK_SPEED)
	camera.fov = lerp(camera.fov, maxf(target_fov, BASE_FOV), delta * 8.0)

	move_and_slide()

func _headbob(time: float) -> Vector3:
	var pos := Vector3.ZERO
	pos.y = sin(time * BOB_FREQ) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2.0) * BOB_AMP
	return pos

func _play_footstep() -> void:
	var active_foot := left_foot if is_left_step else right_foot
	active_foot.stream = SNOW_STEPS.pick_random()
	active_foot.volume_db = -10.0
	active_foot.pitch_scale = randf_range(0.92, 1.08)
	active_foot.play()
	is_left_step = not is_left_step

func _play_landing_sound() -> void:
	left_foot.stream = LAND_1_WAV
	right_foot.stream = LAND_2_WAV
	left_foot.play()
	await get_tree().create_timer(randf_range(0.04, 0.08)).timeout
	if is_instance_valid(right_foot):
		right_foot.play()
