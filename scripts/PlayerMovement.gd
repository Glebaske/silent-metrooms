extends CharacterBody3D
const DASH_REGAIN_WAV = preload("res://sounds/sfx/dash_regain.wav")
const DASH_UNAVAILABLE_WAV = preload("res://sounds/sfx/dash_unavailable.wav")
const LAND_1_WAV = preload("res://sounds/sfx/land_1.wav")
const LAND_2_WAV = preload("res://sounds/sfx/land_2.wav")

var speed
const WALK_SPEED = 5.0
const SPRINT_SPEED = 7.0
const JUMP_VELOCITY = 7.5
@export var mouse_sensitivity: float = 0.0025
@export var dash_strength: float = 30.0
var mouse_sensitivity_setting: float = mouse_sensitivity
const BOB_FREQ = 2.8 # частота покачивания камеры (настр. 2.8)
const BOB_AMP = 0.07 # сила покачивания камеры    (настр. 0.07)

const BASE_FOV = 80.0
const FOV_CHANGE = 2.5
const GRAVITY = 25
var t_bob = 0.0
var is_dash_ready = true
var is_airborn = false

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
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	print(head.global_rotation_degrees)
	print(global_position)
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
			left_foot.play()
			var random_delay = randf_range(0.08, 0.04)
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
	else:
		is_airborn = true
		if arm_left_raycast.is_colliding() || arm_right_raycast.is_colliding():

			if Input.is_action_just_pressed("dash_fwds"):
				if (is_dash_ready):
					dash_sfx.play()
					velocity.x = (-camera.global_transform.basis.z.normalized()).x * dash_strength
					velocity.z = (-camera.global_transform.basis.z.normalized()).z * dash_strength
					velocity.y = (-camera.global_transform.basis.z.normalized()).y * dash_strength / 3
					is_dash_ready = false
				else:
					misc_dash_sfx.stream = DASH_UNAVAILABLE_WAV
					misc_dash_sfx.play()

			velocity.x = lerp(velocity.x, direction.x * speed * 2.75, delta * 1.0)   # множитель дельты здесь ускорение
			velocity.z = lerp(velocity.z, direction.z * speed * 2.75, delta * 1.0)   # воллрайда, я профессионал, не тыкать
			if velocity.y > 0:
				velocity.y = move_toward(velocity.y, -direction.y * speed, delta * 7) # инерция воллрана вверх
			else:
				velocity.y = move_toward(velocity.y, direction.y * speed, delta * 2.5) # инерция воллрана вниз
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 2.5)      # множитель дельты тут остановка в
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 2.5)      # прыжке, не менять, я предприниматель
			velocity.y -= GRAVITY * delta
	
	# покачивание
	t_bob += delta * velocity.length() * float(is_on_floor() || arm_left_raycast.is_colliding() || arm_right_raycast.is_colliding())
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
