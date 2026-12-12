class_name Fighter
extends RefCounted

## Pure combat state machine: timing, damage, block, dodge, stamina.
## No nodes and no physics, so the whole system is testable headless.
## Player and every enemy type share this and only override the tunables.

enum State { IDLE, LIGHT, HEAVY, DODGE, BLOCK, HIT, DEAD }

var max_health := 100.0
var health := 100.0
var stamina_max := 100.0
var stamina := 100.0
var stamina_regen := 26.0
var state: int = State.IDLE
var state_time := 0.0
var facing := Vector3(0.0, 0.0, -1.0)
var hit_applied := false
var last_damage := 0.0
var blocks := 0
var guard_broken := false

var light := {"windup": 0.10, "active": 0.10, "recovery": 0.20, "damage": 10.0, "stamina": 10.0}
var heavy := {"windup": 0.28, "active": 0.14, "recovery": 0.40, "damage": 18.0, "stamina": 22.0}
var dodge := {"time": 0.42, "iframe_start": 0.05, "iframe_end": 0.30, "stamina": 20.0, "speed": 9.0}
var hit_time := 0.30
var block_reduction := 0.8
var block_arc_deg := 110.0
var block_stamina_drain := 0.6
var attack_reach := 2.3
var attack_arc_deg := 80.0


func is_dead() -> bool:
	return state == State.DEAD


func is_busy() -> bool:
	return state == State.LIGHT or state == State.HEAVY or state == State.DODGE or state == State.HIT or state == State.DEAD


func can_start_attack() -> bool:
	return not is_busy() and state != State.BLOCK


func _spend(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	return true


func try_light() -> bool:
	if not can_start_attack() or not _spend(light.stamina):
		return false
	_enter(State.LIGHT)
	return true


func try_heavy() -> bool:
	if not can_start_attack() or not _spend(heavy.stamina):
		return false
	_enter(State.HEAVY)
	return true


func try_dodge() -> bool:
	if is_busy() or not _spend(dodge.stamina):
		return false
	_enter(State.DODGE)
	return true


func set_block(on: bool) -> void:
	if on:
		if can_start_attack():
			_enter(State.BLOCK)
	elif state == State.BLOCK:
		_enter(State.IDLE)


func is_invulnerable() -> bool:
	return state == State.DODGE and state_time >= dodge.iframe_start and state_time <= dodge.iframe_end


func _enter(next: int) -> void:
	state = next
	state_time = 0.0
	hit_applied = false


func tick(delta: float) -> void:
	if state == State.DEAD:
		return
	state_time += delta
	match state:
		State.LIGHT:
			if state_time >= light.windup + light.active + light.recovery:
				_enter(State.IDLE)
		State.HEAVY:
			if state_time >= heavy.windup + heavy.active + heavy.recovery:
				_enter(State.IDLE)
		State.DODGE:
			if state_time >= dodge.time:
				_enter(State.IDLE)
		State.HIT:
			if state_time >= hit_time:
				_enter(State.IDLE)
	if state == State.IDLE or state == State.BLOCK:
		stamina = minf(stamina_max, stamina + stamina_regen * delta)


func in_attack_window() -> bool:
	if state == State.LIGHT:
		return state_time >= light.windup and state_time <= light.windup + light.active
	if state == State.HEAVY:
		return state_time >= heavy.windup and state_time <= heavy.windup + heavy.active
	return false


func consume_hit() -> bool:
	if hit_applied or not in_attack_window():
		return false
	hit_applied = true
	return true


func current_damage() -> float:
	if state == State.LIGHT:
		return light.damage
	if state == State.HEAVY:
		return heavy.damage
	return 0.0


func _facing_attacker(to_attacker: Vector3) -> bool:
	var flat := Vector3(to_attacker.x, 0.0, to_attacker.z)
	if flat.length() < 0.001:
		return true
	flat = flat.normalized()
	var f := Vector3(facing.x, 0.0, facing.z)
	if f.length() < 0.001:
		return true
	f = f.normalized()
	return rad_to_deg(f.angle_to(flat)) <= block_arc_deg * 0.5


func take_hit(amount: float, to_attacker: Vector3) -> Dictionary:
	if state == State.DEAD:
		return {"applied": false, "reason": "dead"}
	if is_invulnerable():
		return {"applied": false, "reason": "dodged"}
	var blocked := state == State.BLOCK and _facing_attacker(to_attacker)
	var dmg := amount
	if blocked:
		dmg = amount * (1.0 - block_reduction)
		stamina -= amount * block_stamina_drain
		blocks += 1
		if stamina <= 0.0:
			stamina = 0.0
			guard_broken = true
			blocked = false
			_enter(State.HIT)
	health = maxf(0.0, health - dmg)
	last_damage = dmg
	var result := {"applied": true, "damage": dmg, "blocked": blocked, "dead": health <= 0.0}
	if health <= 0.0:
		_enter(State.DEAD)
	elif not blocked and state != State.HIT:
		_enter(State.HIT)
	return result
