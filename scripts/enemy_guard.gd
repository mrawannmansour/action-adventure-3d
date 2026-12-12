extends CharacterBody3D

## Guard: slow, shield up. Blocks frontal hits, so the player has to flank or break the guard.

const GRAVITY := 24.0
const SPEED := 2.7
const STRIKE_RANGE := 2.4
const BLOCK_RANGE := 3.2

var fighter: Fighter
var target: Node3D
var cooldown := 0.0
var struck := false
var dead_time := 0.0
var body_mat: StandardMaterial3D
var flash := 0.0
var blocking := false
var block_timer := 0.0
var exposed_timer := 0.0

@onready var mesh: MeshInstance3D = $Mesh


func setup(player: Node3D) -> void:
	target = player


func _ready() -> void:
	fighter = Fighter.new()
	fighter.max_health = 95.0
	fighter.health = 95.0
	fighter.stamina_max = 100.0
	fighter.stamina = 100.0
	fighter.block_reduction = 0.92
	fighter.block_arc_deg = 150.0
	fighter.block_stamina_drain = 1.4
	fighter.attack_reach = STRIKE_RANGE
	fighter.light = {"windup": 0.68, "active": 0.14, "recovery": 0.75, "damage": 18.0, "stamina": 16.0}
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.35, 0.38, 0.5)
	body_mat.roughness = 0.8
	mesh.material_override = body_mat
	add_to_group("enemies")


func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	if flash > 0.0:
		flash -= delta
		body_mat.albedo_color = Color(1.0, 0.9, 0.8) if flash > 0.0 else Color(0.35, 0.38, 0.5)

	if fighter.is_dead():
		dead_time += delta
		velocity = Vector3.ZERO
		mesh.rotation.z = lerpf(mesh.rotation.z, 1.4, clampf(delta * 4.0, 0.0, 1.0))
		if dead_time > 5.0:
			queue_free()
		return

	fighter.tick(delta)
	cooldown = maxf(0.0, cooldown - delta)
	block_timer = maxf(0.0, block_timer - delta)
	exposed_timer = maxf(0.0, exposed_timer - delta)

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
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if fighter.in_attack_window() and not struck:
			struck = true
			_resolve_strike(to_target, dist)
		move_and_slide()
		return

	struck = false
	if dist > STRIKE_RANGE * 0.9:
		blocking = false
		fighter.set_block(false)
		velocity.x = fighter.facing.x * SPEED
		velocity.z = fighter.facing.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if exposed_timer <= 0.0 and cooldown <= 0.0 and fighter.stamina > 30.0:
			blocking = false
			fighter.set_block(false)
			if fighter.try_light():
				cooldown = 1.6
				block_timer = 1.2
		else:
			if not blocking and fighter.can_start_attack() and fighter.stamina > 12.0:
				blocking = true
				fighter.set_block(true)
	move_and_slide()


func _resolve_strike(to_target: Vector3, dist: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if dist > STRIKE_RANGE + 0.5:
		return
	if target.has_method("take_hit"):
		target.take_hit(float(fighter.light.damage), to_target.normalized())


func take_damage(amount: float, from_position: Vector3) -> Dictionary:
	var to_attacker := from_position - global_position
	to_attacker.y = 0.0
	# A guard keeps the shield up while it is idle, even before the first physics frame.
	if not blocking and fighter.state == Fighter.State.IDLE:
		blocking = true
		fighter.set_block(true)
	var result := fighter.take_hit(amount, to_attacker.normalized())
	if bool(result.get("applied", false)):
		flash = 0.12
		if bool(result.get("blocked", false)):
			exposed_timer = 0.0
		else:
			exposed_timer = 0.55
			blocking = false
			fighter.set_block(false)
			var push := -to_attacker.normalized() * 1.6
			velocity.x = push.x
			velocity.z = push.z
	return result
