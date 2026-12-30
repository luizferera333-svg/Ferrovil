extends CharacterBody3D

@export var walk_speed := 7.0
@export var acceleration := 18.0
@export var look_sensitivity := 0.0025
var camera: Camera3D
var pitch := 0.0
var joystick := Vector2.ZERO
var touch_look := Vector2.ZERO
var gravity := 18.0

func _ready() -> void:
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.38
	capsule.shape = shape
	add_child(capsule)
	camera = Camera3D.new()
	camera.position.y = 0.62
	camera.current = true
	add_child(camera)
	floor_snap_length = 0.3

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if joystick.length() > 0.1:
		input = joystick
	var direction := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	velocity.x = move_toward(velocity.x, direction.x * walk_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * walk_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = 6.0
	move_and_slide()

func look_by(delta_look: Vector2) -> void:
	rotate_y(-delta_look.x * look_sensitivity)
	pitch = clamp(pitch - delta_look.y * look_sensitivity, -1.35, 1.35)
	camera.rotation.x = pitch
