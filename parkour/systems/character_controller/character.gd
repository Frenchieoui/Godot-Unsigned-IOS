extends CharacterBody3D

@onready var camera_pivot: Node3D = %CameraPivot
@onready var camera_3d: Camera3D = %Camera3D
@onready var spring_arm: SpringArm3D = camera_pivot.get_node("SpringArm3D")
@onready var character: Node3D = $character
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var follow_velocity: Node3D = $FollowVelocity
@onready var follow_velocity_scale: Node3D = $FollowVelocity/Scale
@onready var max_vault_raycast: RayCast3D = $FollowVelocity/Scale/MaxVaultRayCast
@onready var vault_raycast: RayCast3D = $FollowVelocity/Scale/VaultRayCast
@onready var step_raycast: RayCast3D = $FollowVelocity/Scale/StepRayCast
@onready var will_be_on_floor_raycast: RayCast3D = $FollowVelocity/Scale/WillBeOnFloorRayCast
@onready var hang_position_raycast: RayCast3D = $FollowVelocity/HangPositionRayCast
@onready var max_hang_raycast: RayCast3D = $FollowVelocity/MaxHangRayCast
@onready var hang_normal_raycast: RayCast3D = $FollowVelocity/HangNormalRayCast
@onready var animation: Node = $Animation
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var playback = animation_tree.get("parameters/playback")
@onready var tag: Label3D = $Tag

@export_group("Movement")
@export_range(0.1, 10.0, 0.1, "or_greater") var walk_speed: float = 1.8
@export_range(0.1, 30.0, 0.1, "or_greater") var sprint_speed: float = 6.0
@export_range(1.0, 20.0, 0.1) var jump_velocity: float = 4.5

@export_group("Camera")
@export_range(0.0, 1.0, 0.001) var mouse_sensitivity: float = 0.003
## Maximum vertical camera tilt angle in radians (prevents over-rotation).
@export_range(0.0, 1.57, 0.01) var tilt_limit: float = deg_to_rad(75)
## Speed at which the character mesh rotates to face movement direction.
@export_range(0.1, 50.0, 0.1) var rotation_speed: float = 10.0
## Speed at which the camera transitions between modes.
@export_range(1.0, 20.0, 0.1) var camera_transition_speed: float = 8.0

var input_dir: Vector2 = Vector2.ZERO
var input_strength: float = 0.0
var direction: Vector3 = Vector3.ZERO
@export var is_sprinting: bool = false
@export var is_jumping: bool = false
@export var is_vaulting: bool = false
@export var is_stepping: bool = false
@export var is_sliding: bool = false
@export var is_hanging: bool = false
@export var is_kicking_wall: bool = false
var last_vault_timer: float = 0
var max_speed: float = 0
var player_hanging_position = Vector3.ZERO
var hanging_position = Vector3.ZERO
var hanging_normal = Vector3.ZERO
var last_jump_timer: float = 0
var last_hang_timer: float = 0
var last_slide_start_timer: float = 0
var last_wall_kick_normal = Vector3.ZERO
@export var last_wall_kick_timer: float = 0
@export var currently_on_floor: bool = true

var frozen: bool = false

var target_camera_distance: float = 3.5
var is_transitioning_camera: bool = false

@export var multiplayer_position = Vector3()
@export var multiplayer_rotation = Vector3()

var tag_text = "bro is cooked"

func _enter_tree() -> void:
	set_multiplayer_authority(int(name))

func _ready() -> void:
	tag.text = tag_text
	collision.shape = collision.shape.duplicate(true)
	
	if not is_multiplayer_authority():
		return
		
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring_arm.spring_length = target_camera_distance
	
	camera_3d.current = is_multiplayer_authority()

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		_handle_collision_size(delta)
		global_position = Utils.lerp_dt(global_position, multiplayer_position, 20, delta)
		character.global_rotation.y = Utils.lerp_angle_dt(character.global_rotation.y, multiplayer_rotation.y, 20, delta)
		return
		
	currently_on_floor = is_on_floor() # for multiplayer anims
	
	_handle_vault(delta)
	_handle_gravity_and_jump(delta)

	if frozen:
		handle_frozen_movement()
		move_and_slide()
		return
	
	_handle_hanging(delta)
	_handle_sliding(delta)
	_handle_movement_input()
	_handle_character_rotation(delta)
	_apply_movement(delta)
	_handle_collision_size(delta)
	_handle_step(delta)
	move_and_slide()
	
	multiplayer_position = global_position
	multiplayer_rotation = character.global_rotation
	
func handle_frozen_movement() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	input_dir = Vector2.ZERO
	is_sprinting = false
	
func _handle_hanging(delta: float) -> void:
	last_hang_timer += delta
	var flat_velocity = Vector3(velocity.x, 0, velocity.z)
	max_hang_raycast.target_position.z = -0.5 - flat_velocity.length() * 0.1
	hang_position_raycast.position.z = max_hang_raycast.target_position.z
	var something_to_hang = not max_hang_raycast.is_colliding() and hang_position_raycast.is_colliding()
	
	if something_to_hang:
		hang_normal_raycast.position = max_hang_raycast.position
		hang_normal_raycast.position.y -= max_hang_raycast.global_position.y - hang_position_raycast.get_collision_point().y
		hang_normal_raycast.target_position = hang_normal_raycast.to_local(hang_position_raycast.get_collision_point()) * 1.1
	if not is_sliding and not is_on_floor() and something_to_hang and last_jump_timer > 0.25 and not input_dir.is_zero_approx() and hang_normal_raycast.is_colliding():
		if not is_hanging:
			hanging_position = hang_normal_raycast.get_collision_point()
			hanging_position.y = hang_position_raycast.get_collision_point().y
			hanging_normal = hang_normal_raycast.get_collision_normal()
			player_hanging_position = hanging_position + hanging_normal * collision.shape.radius
			player_hanging_position.y -= 0.42
		is_hanging = true
	if is_hanging:
		velocity = (player_hanging_position - global_position) * 5
	if last_hang_timer < 0.5 and input_dir.is_zero_approx():
		velocity += -hanging_normal * delta * 25
	
func _handle_sliding(delta: float) -> void:
	last_slide_start_timer += delta
	if Input.is_action_just_pressed("slide") and is_on_floor() and velocity.length_squared() > 1:
		last_slide_start_timer = 0
		is_sliding = true
	if is_sliding:
		if last_slide_start_timer < 0.25:
			velocity += velocity * delta * 1
		var normal = will_be_on_floor_raycast.get_collision_normal()
		var vertical_dot = normal.dot(Vector3.UP)
		var is_slope = vertical_dot < 1 and vertical_dot > 0
		var flat_normal = normal
		flat_normal.y = 0
		var velocity_dot = flat_normal.dot(Vector3(velocity.x, 0, velocity.z).normalized())
		if is_slope:
			velocity += Vector3.DOWN.slide(normal) * delta * 10
		else:
			velocity.x = Utils.lerpf_dt(velocity.x, 0, 0.5, delta)
			velocity.z  = Utils.lerpf_dt(velocity.z, 0, 0.5, delta)
		if not is_on_floor() and velocity.y < -1:
			var flat_velocity = velocity
			flat_velocity.y = 0
			velocity += flat_velocity.normalized() * -velocity.y * delta * 1
			velocity.y -= delta * 5
		
	if Input.is_action_just_released("slide"):
		set_max_speed_from_velocity()
		is_sliding = false

func _handle_gravity_and_jump(delta: float) -> void:
	last_wall_kick_timer += delta
	is_kicking_wall = false
	
	if is_on_floor():
		last_wall_kick_normal = Vector3.ZERO
	
	last_jump_timer += delta
	if not is_on_floor():
		velocity += get_gravity() * delta
		is_jumping = velocity.y > 0
	else:
		is_jumping = false
		
	var is_wall_kicking = not is_vaulting and not is_hanging and not is_on_floor() and step_raycast.is_colliding() and not step_raycast.get_collision_normal().is_equal_approx(last_wall_kick_normal) and step_raycast.get_collision_normal().y == 0

	if not frozen and not is_vaulting and Input.is_action_just_pressed("jump") and (is_on_floor() or will_be_on_floor_raycast.is_colliding() or last_vault_timer < 0.25 or is_hanging or is_wall_kicking):
		velocity.y = jump_velocity * (1.25 if last_vault_timer < 0.25 and is_on_floor() else 1) * (1.5 if is_hanging or is_kicking_wall else 1) * (0.75 if is_sliding else 1)
		if is_sliding:
			is_sliding = false
			velocity += direction * 2.5
		if is_hanging:
			last_hang_timer = 0
			is_hanging = false
		if is_wall_kicking:
			last_wall_kick_normal = step_raycast.get_collision_normal()
			velocity += last_wall_kick_normal * 10
			last_wall_kick_timer = 0
			is_kicking_wall = true
		set_max_speed_from_velocity()
		is_jumping = true
		last_jump_timer = 0
		
func set_max_speed_from_velocity() -> void:
	var flat_velocity = velocity
	flat_velocity.y = 0
	max_speed = flat_velocity.length()

func _handle_movement_input() -> void:
	input_dir = Input.get_vector("left", "right", "forward", "backward")
	input_strength = minf(input_dir.length(), 1.0)
	
	var camera_basis = Transform3D(Basis(Vector3.UP, camera_pivot.rotation.y), Vector3.ZERO).basis
	direction = (camera_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	follow_velocity.rotation.y = atan2(direction.x, direction.z) + PI

func _handle_character_rotation(delta: float) -> void:
	if not is_sliding or not is_on_floor():
		character.rotation.x = Utils.lerp_angle_dt(character.rotation.x, 0, rotation_speed, delta)

	var hang_jump_anim = animation.playback.get_current_node() == "hang_jump"
	var kick_wall_anim = animation.playback.get_current_node() == "kick_wall"
	var not_moving = input_dir.is_equal_approx(Vector2.ZERO) or velocity.is_equal_approx(Vector3.ZERO)
	if (not_moving or hang_jump_anim or kick_wall_anim) and not is_hanging:
		return
	var forward = direction
	
	if is_hanging:
		forward = -hanging_normal
		
	if is_sliding:
		forward = velocity
		var normal = will_be_on_floor_raycast.get_collision_normal()
		var flat_forward = Vector3(forward.x, 0, forward.z).normalized()
		character.rotation.x = Utils.lerp_angle_dt(character.rotation.x, normal.dot(flat_forward) * PI / 3, rotation_speed, delta)
		
	var angle = atan2(forward.x, forward.z)
	character.rotation.y = Utils.lerp_angle_dt(character.rotation.y, angle, rotation_speed, delta)

func _apply_movement(delta: float) -> void:
	var is_moving = input_dir != Vector2.ZERO
	is_sprinting = not Input.is_action_pressed("sprint") and is_moving
	
	var target_speed: float
	if is_sprinting:
		target_speed = sprint_speed
	else:
		target_speed = walk_speed
	
	var rate = 10
	
	if is_on_floor():
		max_speed = target_speed * input_strength
		
	max_speed = maxf(max_speed, target_speed)
	
	if not is_sliding and not is_hanging:
		if direction:
			velocity.x = Utils.lerpf_dt(velocity.x, direction.x * max_speed, rate, delta)
			velocity.z = Utils.lerpf_dt(velocity.z, direction.z * max_speed, rate, delta)
		else:
			velocity.x = Utils.lerpf_dt(velocity.x, 0, rate, delta)
			velocity.z = Utils.lerpf_dt(velocity.z, 0, rate, delta)
	
	var flat_velocity = velocity
	flat_velocity.y = 0
	if not is_on_floor() and flat_velocity.length() < max_speed:
		max_speed = maxf(flat_velocity.length(), target_speed)
		
func _handle_collision_size(delta: float) -> void:
	
	if currently_on_floor and not is_sliding:
		collision.shape.height = Utils.lerpf_dt(collision.shape.height, 1.799, 10, delta)
	elif is_sliding:
		collision.shape.height = Utils.lerpf_dt(collision.shape.height, 0.7, 10, delta)
	elif not currently_on_floor or is_hanging:
		collision.shape.height = Utils.lerpf_dt(collision.shape.height, 1, 10, delta)
		
	if not currently_on_floor and velocity.y < 0 or is_hanging:
		collision.position.y = Utils.lerpf_dt(collision.position.y, -0.1, 10, delta)
	elif not currently_on_floor and velocity.y > 0:
		collision.position.y = Utils.lerpf_dt(collision.position.y, 0.7, 10, delta)
	else:
		collision.position.y = Utils.lerpf_dt(collision.position.y, 0.082, 10, delta)
		
	if is_sliding:
		character.position.y = -0.5 + collision.shape.height / 2
	elif is_hanging:
		character.position.y = -1.5
	else:
		character.position.y = -0.8


	
	follow_velocity_scale.scale.y = remap(collision.shape.height, 1, 1.799, 0.5, 1)
		
func _handle_vault(delta: float) -> void:
	last_vault_timer += delta
	var flat_velocity = velocity
	flat_velocity.y = 0
	max_vault_raycast.target_position.z = -direction.length() * 0.5 - flat_velocity.length() * 0.25
	vault_raycast.target_position.z = max_vault_raycast.target_position.z
	var normal = step_raycast.get_collision_normal()
	var something_to_vault: bool = vault_raycast.is_colliding() and not max_vault_raycast.is_colliding()
	var moving = not direction.is_zero_approx()
	if something_to_vault and moving and normal.y < 0.1 and normal.y > -0.1 and not is_sliding and not is_hanging and (Input.is_action_just_pressed("jump") or not is_on_floor()):
		if not is_vaulting:
			last_vault_timer = 0
		is_vaulting = true
		velocity += direction * delta * 15
		set_max_speed_from_velocity()
		if velocity.y < 3:
			velocity.y += 65 * delta
	else:
		is_vaulting = false

func _handle_step(delta: float) -> void:
	var flat_velocity = velocity
	flat_velocity.y = 0
	step_raycast.target_position.z = -direction.length() * 0.5 - flat_velocity.length() * 0.1
	var normal = step_raycast.get_collision_normal()
	vault_raycast.target_position = step_raycast.target_position
	var something_to_step = not vault_raycast.is_colliding() and step_raycast.is_colliding()
	var vertical_dot = normal.dot(Vector3.UP)
	var is_slope = vertical_dot < 1 and vertical_dot > 0
	if something_to_step and normal.y < 0.1 and normal.y > -0.1 and not is_sliding and not is_slope and not is_hanging and not is_vaulting and is_on_floor():
		is_stepping = true
		if velocity.y < 2:
			velocity.y += 25 * delta
	else:
		is_stepping = false

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
		
	if frozen:
		return

	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.x -= event.relative.y * mouse_sensitivity
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, -tilt_limit, tilt_limit)
		camera_pivot.rotation.y += -event.relative.x * mouse_sensitivity
