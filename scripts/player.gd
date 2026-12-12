extends CharacterBody3D

signal jumped

const GRAVITY := 24.0
const JUMP_VELOCITY := 8.0
const MAX_SPEED := 5.5
const ACCEL := 14.0
const TURN_SPEED := 10.0

var move_input := Vector2.ZERO
var camera_yaw := 0.0
var alive := true

@onready var mesh_root: Node3D = $MeshRoot


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y <= 0.0:
		velocity.y = -0.5

	var direction := Vector3(move_input.x, 0.0, move_input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	if direction.length() > 0.05:
		direction = direction.rotated(Vector3.UP, camera_yaw)
		var target := direction * MAX_SPEED
		velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
		velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
		var desired_yaw := atan2(-direction.x, -direction.z)
		mesh_root.rotation.y = lerp_angle(mesh_root.rotation.y, desired_yaw, TURN_SPEED * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * delta)

	move_and_slide()


func jump() -> void:
	if not alive:
		return
	if is_on_floor():
		velocity.y = JUMP_VELOCITY
		jumped.emit()
