extends SceneTree

var fails := 0


func check(label: String, cond: bool) -> void:
	if cond:
		print("PASS  ", label)
	else:
		fails += 1
		print("FAIL  ", label)


func _initialize() -> void:
	_test_light_timing()
	_test_heavy_and_stamina()
	_test_block_and_guard_break()
	_test_dodge_iframes()
	_test_death()


var frames := 0
var await_frames := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 3:
		return false
	_test_enemy_ai()
	print("---- fails: ", fails, " ----")
	quit(1 if fails > 0 else 0)
	return true


func _test_light_timing() -> void:
	var f := Fighter.new()
	check("starts idle", f.state == Fighter.State.IDLE)
	check("light accepted", f.try_light())
	check("light costs stamina", f.stamina < f.stamina_max)
	check("busy during light", f.is_busy())
	f.tick(0.05)
	check("no hit window during windup", not f.consume_hit())
	f.tick(0.08)
	check("hit window opens after windup", f.consume_hit())
	check("one hit per swing", not f.consume_hit())
	f.tick(0.6)
	check("light returns to idle", f.state == Fighter.State.IDLE)


func _test_heavy_and_stamina() -> void:
	var f := Fighter.new()
	check("heavy accepted", f.try_heavy())
	check("heavy damage above light", float(f.heavy.damage) > float(f.light.damage))
	f.stamina = 5.0
	f.state = Fighter.State.IDLE
	check("no attack without stamina", not f.try_heavy())
	f.tick(2.0)
	check("stamina regenerates", f.stamina > 5.0)


func _test_block_and_guard_break() -> void:
	var f := Fighter.new()
	f.facing = Vector3(0, 0, -1)
	f.set_block(true)
	check("block state entered", f.state == Fighter.State.BLOCK)
	var r := f.take_hit(20.0, Vector3(0, 0, -1))
	check("frontal hit is blocked", bool(r.blocked))
	check("block reduces damage", float(r.damage) < 20.0)
	check("block does not stagger", f.state == Fighter.State.BLOCK)
	var back := f.take_hit(20.0, Vector3(0, 0, 1))
	check("hit from behind is not blocked", not bool(back.blocked))
	check("unblocked hit staggers", f.state == Fighter.State.HIT)

	var g := Fighter.new()
	g.facing = Vector3(0, 0, -1)
	g.set_block(true)
	g.stamina = 6.0
	g.take_hit(30.0, Vector3(0, 0, -1))
	check("guard breaks at zero stamina", g.guard_broken)


func _test_dodge_iframes() -> void:
	var f := Fighter.new()
	check("dodge accepted", f.try_dodge())
	var early := f.take_hit(15.0, Vector3(0, 0, -1))
	check("no invulnerability before iframe start", bool(early.applied))
	var d := Fighter.new()
	d.try_dodge()
	d.tick(0.12)
	var mid := d.take_hit(15.0, Vector3(0, 0, -1))
	check("dodge i-frames avoid damage", not bool(mid.applied))
	check("dodge keeps health", is_equal_approx(d.health, d.max_health))


func _test_death() -> void:
	var f := Fighter.new()
	f.health = 8.0
	var r := f.take_hit(20.0, Vector3(0, 0, -1))
	check("lethal hit kills", bool(r.dead))
	check("dead state", f.is_dead())
	check("dead cannot act", not f.try_light())
	check("dead takes no more damage", not bool(f.take_hit(5.0, Vector3(0, 0, -1)).applied))


func _test_enemy_ai() -> void:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	var enemies := get_nodes_in_group("enemies")
	check("enemies spawned", enemies.size() >= 1)
	var e = enemies[0]
	check("enemy has fighter", e.fighter != null)
	check("enemy has its own stats", float(e.fighter.max_health) < float(scene.player.fighter.max_health))
	var before: float = e.fighter.health
	e.take_damage(12.0, e.global_position + Vector3(0, 0, 3))
	check("enemy takes damage", e.fighter.health < before)
	check("enemy staggers when hit", e.fighter.state == Fighter.State.HIT or e.fighter.is_dead())
	var guard = load("res://scenes/enemy_guard.tscn").instantiate()
	guard.position = Vector3(2, 0, -6)
	scene.add_child(guard)
	guard.setup(scene.player)
	await_frames = 0
	check("guard has own stats", float(guard.fighter.max_health) > float(e.fighter.max_health))
	var g_before: float = guard.fighter.health
	var front = guard.take_damage(20.0, guard.global_position + guard.fighter.facing * 2.0)
	check("guard blocks a frontal hit", bool(front.blocked))
	check("guard blocks most of the damage", float(front.damage) < 20.0 * 0.25)
	check("blocked hit does not stagger guard", guard.fighter.state != Fighter.State.HIT)
	var back = guard.take_damage(20.0, guard.global_position - guard.fighter.facing * 2.0)
	check("guard takes full damage from behind", not bool(back.blocked))
	check("guard still loses health overall", guard.fighter.health < g_before)

	var p_before: float = scene.player.fighter.health
	scene.player.take_hit(9.0, Vector3(0, 0, 1))
	check("player takes damage", scene.player.fighter.health < p_before)
