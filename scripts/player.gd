extends CharacterBody3D

signal jumped
signal attack_window(damage: float, reach: float, arc_deg: float)
signal damaged(amount: float, blocked: bool)
signal died

const GRAVITY := 24.0
const JUMP_VELOCITY := 8.0
const MAX_SPEED := 5.5
const ACCEL := 14.0
const TURN_SPEED := 10.0
const DODGE_MOVE_TIME := 0.26

var move_input := Vector2.ZERO
var camera_yaw := 0.0
var alive := true
var fighter: Fighter
var dodge_dir := Vector3.ZERO
var climb := ClimbController.new()
var climb_wanted := false

@onready var mesh_root: Node3D = $MeshRoot


func _ready() -> void:
	fighter = Fighter.new()
	fighter.max_health = 100.0
	fighter.health = 100.0
	fighter.attack_reach = 2.3
	fighter.attack_arc_deg = 85.0
	fighter.light = {"windup": 0.10, "active": 0.10, "recovery": 0.20, "damage": 10.0, "stamina": 9.0}
	fighter.heavy = {"windup": 0.30, "active": 0.14, "recovery": 0.38, "damage": 20.0, "stamina": 20.0}
	fighter.dodge = {"time": 0.40, "iframe_start": 0.04, "iframe_end": 0.28, "stamina": 18.0, "speed": 9.5}


func forward() -> Vector3:
	return -mesh_root.global_transform.basis.z


func _physics_process(delta: float) -> void:
	if climb.active:
		var step := climb.tick(delta)
		if step.has("position"):
			global_position = step.position
		velocity = Vector3.ZERO
		return
	climb.tick(delta)

	fighter.facing = forward()
	fighter.tick(delta)

	if fighter.in_attack_window() and fighter.consume_hit():
		attack_window.emit(fighter.current_damage(), fighter.attack_reach, fighter.attack_arc_deg)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y <= 0.0:
		velocity.y = -0.5

	var locked := fighter.state == Fighter.State.HIT or fighter.state == Fighter.State.DEAD
	var attacking := fighter.state == Fighter.State.LIGHT or fighter.state == Fighter.State.HEAVY

	if fighter.state == Fighter.State.DODGE and fighter.state_time <= DODGE_MOVE_TIME:
		velocity.x = dodge_dir.x * float(fighter.dodge.speed)
		velocity.z = dodge_dir.z * float(fighter.dodge.speed)
		move_and_slide()
		return

	var direction := Vector3(move_input.x, 0.0, move_input.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	if direction.length() > 0.05 and not locked and not attacking and fighter.state != Fighter.State.BLOCK:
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

	if climb_wanted and climb.can_start() and is_on_wall() and is_on_floor():
		var landing = ClimbController.find_ledge(get_world_3d().direct_space_state, global_position, forward(), get_rid())
		if landing != null:
			climb.start(global_position, landing)
			velocity = Vector3.ZERO
			return


func jump() -> void:
	if not alive or fighter.is_busy() or fighter.state == Fighter.State.BLOCK:
		return
	if is_on_floor():
		velocity.y = JUMP_VELOCITY
		jumped.emit()


func attack_light() -> bool:
	if not alive or not fighter.try_light():
		return false
	face_camera_forward()
	return true


func attack_heavy() -> bool:
	if not alive or not fighter.try_heavy():
		return false
	face_camera_forward()
	return true


func dodge() -> bool:
	if not alive or not fighter.try_dodge():
		return false
	var dir := Vector3(move_input.x, 0.0, move_input.y)
	if dir.length() < 0.1:
		dir = forward()
	dir = dir.rotated(Vector3.UP, camera_yaw) if move_input.length() > 0.1 else dir
	dodge_dir = dir.normalized()
	return true


func set_block(on: bool) -> void:
	if not alive:
		return
	fighter.set_block(on)


func face_camera_forward() -> void:
	mesh_root.rotation.y = camera_yaw


func face_towards(point: Vector3) -> void:
	var to := point - global_position
	if Vector3(to.x, 0.0, to.z).length() < 0.05:
		return
	mesh_root.rotation.y = atan2(-to.x, -to.z)


func take_hit(amount: float, to_attacker: Vector3) -> Dictionary:
	var result := fighter.take_hit(amount, to_attacker)
	if bool(result.get("applied", false)):
		damaged.emit(float(result.get("damage", 0.0)), bool(result.get("blocked", false)))
		if fighter.is_dead() and alive:
			alive = false
			died.emit()
	return result
