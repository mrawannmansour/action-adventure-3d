extends CharacterBody3D

## Scavenger: fast melee enemy. Winds up, lunges, recovers; gets punished in the recovery.

const GRAVITY := 24.0
const SPEED := 4.1
const STRIKE_RANGE := 2.0
const LUNGE_SPEED := 7.5
const LUNGE_TIME := 0.22

var fighter: Fighter
var target: Node3D
var cooldown := 0.0
var struck := false
var dead_time := 0.0
var body_mat: StandardMaterial3D
var flash := 0.0

@onready var mesh: MeshInstance3D = $Mesh


func setup(player: Node3D) -> void:
	target = player


func _ready() -> void:
	fighter = Fighter.new()
	fighter.max_health = 55.0
	fighter.health = 55.0
	fighter.attack_reach = STRIKE_RANGE
	fighter.light = {"windup": 0.42, "active": 0.12, "recovery": 0.55, "damage": 11.0, "stamina": 12.0}
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.62, 0.24, 0.22)
	body_mat.roughness = 0.85
	mesh.material_override = body_mat
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	if flash > 0.0:
		flash -= delta
		body_mat.albedo_color = Color(1.0, 0.85, 0.7) if flash > 0.0 else Color(0.62, 0.24, 0.22)

	if fighter.is_dead():
		dead_time += delta
		velocity = Vector3.ZERO
		mesh.rotation.z = lerpf(mesh.rotation.z, 1.4, clampf(delta * 4.0, 0.0, 1.0))
		if dead_time > 5.0:
			queue_free()
		return

	fighter.tick(delta)
	cooldown = maxf(0.0, cooldown - delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5

	if target == null or not is_instance_valid(target):
		move_and_slide()
		return

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist > 0.01:
		fighter.facing = to_target.normalized()
		mesh.rotation.y = atan2(-to_target.x, -to_target.z)

	if fighter.state == Fighter.State.LIGHT:
		if fighter.state_time <= LUNGE_TIME and dist > 1.2:
			velocity.x = fighter.facing.x * LUNGE_SPEED
			velocity.z = fighter.facing.z * LUNGE_SPEED
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if fighter.in_attack_window() and not struck:
			struck = true
			_resolve_strike(to_target, dist)
	else:
		struck = false
		if dist > STRIKE_RANGE * 0.85:
			velocity.x = fighter.facing.x * SPEED
			velocity.z = fighter.facing.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if cooldown <= 0.0 and fighter.try_light():
				cooldown = 1.15

	move_and_slide()


func _resolve_strike(to_target: Vector3, dist: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if dist > STRIKE_RANGE + 0.4:
		return
	if target.has_method("take_hit"):
		target.take_hit(float(fighter.light.damage), to_target.normalized())


func take_damage(amount: float, from_position: Vector3) -> Dictionary:
	var to_attacker := (from_position - global_position)
	to_attacker.y = 0.0
	var result := fighter.take_hit(amount, to_attacker.normalized())
	if bool(result.get("applied", false)):
		flash = 0.12
		var push := -to_attacker.normalized() * 2.2
		velocity.x = push.x
		velocity.z = push.z
	return result
