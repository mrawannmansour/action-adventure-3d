extends Node3D

const STICK_RADIUS := 110.0
const ENEMY_SCENE := preload("res://scenes/enemy_scavenger.tscn")
const GUARD_SCENE := preload("res://scenes/enemy_guard.tscn")
const LOCK_CONE_DEG := 70.0
const LOCK_RANGE := 18.0

@onready var player: CharacterBody3D = $Player
@onready var camera_rig: Node3D = $CameraRig
@onready var hud: Control = $UI/HUD
@onready var jump_button: Button = $UI/HUD/JumpButton
@onready var debug_label: Label = $UI/HUD/DebugLabel

var move_vector := Vector2.ZERO
var stick_touch := -1
var stick_center := Vector2.ZERO
var camera_touch := -1
var camera_last := Vector2.ZERO
var jump_queued := false
var locked: Node3D = null
var spawn_points := [Vector3(0, 0, -8), Vector3(4.5, 0, -12), Vector3(-5, 0, -14)]
var guard_points := [Vector3(-2.0, 0, -18), Vector3(7.0, 0, -20)]
var down_timer := 0.0
var kills := 0
var hitstop := 0.0
var respawn_queue: Array = []


func _ready() -> void:
	camera_rig.target = player
	jump_button.button_down.connect(_on_jump_pressed)
	player.attack_window.connect(_on_attack_window)
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_player_died)
	_setup_combat_buttons()
	for p in spawn_points:
		_spawn_enemy(p)
	for p in guard_points:
		_spawn_guard(p)
	debug_label.text = "combat prototype"
	set_process(true)


func _setup_combat_buttons() -> void:
	var b: Dictionary = hud.build_combat_buttons()
	b.attack.pressed.connect(func(): _attack("light"))
	b.heavy.pressed.connect(func(): _attack("heavy"))
	b.dodge.pressed.connect(func(): player.dodge())
	b.block.button_down.connect(func(): player.set_block(true))
	b.block.button_up.connect(func(): player.set_block(false))
	b.lock.pressed.connect(_toggle_lock)


func _attack(kind: String) -> void:
	if locked != null and is_instance_valid(locked):
		player.face_towards(locked.global_position)
	if kind == "light":
		player.attack_light()
	else:
		player.attack_heavy()


func _spawn_enemy(pos: Vector3) -> void:
	var e := ENEMY_SCENE.instantiate()
	e.position = pos
	add_child(e)
	e.setup(player)
	e.tree_exiting.connect(func(): _on_enemy_gone("scav", pos))


func _spawn_guard(pos: Vector3) -> void:
	var g := GUARD_SCENE.instantiate()
	g.position = pos
	add_child(g)
	g.setup(player)
	g.tree_exiting.connect(func(): _on_enemy_gone("guard", pos))


func _on_enemy_gone(kind: String, pos: Vector3) -> void:
	kills += 1
	hud.set_kills(kills)
	respawn_queue.append({"kind": kind, "pos": pos, "time": 6.0})


func _toggle_lock() -> void:
	if locked != null and is_instance_valid(locked):
		locked = null
		return
	var best: Node3D = null
	var best_dist := LOCK_RANGE
	var fwd: Vector3 = player.forward()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var to_e: Vector3 = e.global_position - player.global_position
		to_e.y = 0.0
		var dist := to_e.length()
		if dist < 0.01 or dist > best_dist:
			continue
		if rad_to_deg(fwd.angle_to(to_e.normalized())) > LOCK_CONE_DEG:
			continue
		best = e
		best_dist = dist
	locked = best


func _on_attack_window(damage: float, reach: float, arc_deg: float) -> void:
	var fwd: Vector3 = player.forward()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var to_e: Vector3 = e.global_position - player.global_position
		to_e.y = 0.0
		if to_e.length() > reach:
			continue
		if rad_to_deg(fwd.angle_to(to_e.normalized())) > arc_deg * 0.5:
			continue
		var res = e.take_damage(damage, player.global_position)
		if res is Dictionary:
			_register_hit_feedback(bool(res.get("applied", false)), bool(res.get("blocked", false)))


func _register_hit_feedback(applied: bool, blocked: bool) -> void:
	if blocked:
		camera_rig.shake(0.06, 0.12)
		hitstop = 0.03
		Engine.time_scale = 0.4
		return
	if applied:
		camera_rig.shake(0.12, 0.16)
		hitstop = 0.055
		Engine.time_scale = 0.25


func _on_player_damaged(amount: float, blocked: bool) -> void:
	camera_rig.shake(0.05 if blocked else 0.16, 0.2)
	hud.set_health(player.fighter.health, player.fighter.max_health)


func _on_player_died() -> void:
	down_timer = 2.5
	debug_label.text = "DOWN"


func _on_jump_pressed() -> void:
	jump_queued = true


var perf_timer := 0.0


func _process(delta: float) -> void:
	if locked != null and (not is_instance_valid(locked) or locked.fighter.is_dead()):
		locked = null
	if locked != null and is_instance_valid(locked):
		var to_l: Vector3 = locked.global_position - player.global_position
		var want_yaw := atan2(-to_l.x, -to_l.z)
		camera_rig.yaw = lerp_angle(camera_rig.yaw, want_yaw, clampf(delta * 6.0, 0.0, 1.0))

	if hitstop > 0.0:
		hitstop -= delta / maxf(Engine.time_scale, 0.001)
		if hitstop <= 0.0:
			Engine.time_scale = 1.0
	else:
		Engine.time_scale = 1.0

	if respawn_queue.size() > 0:
		for entry in respawn_queue.duplicate():
			entry.time -= delta
			if entry.time <= 0.0:
				respawn_queue.erase(entry)
				if entry.kind == "guard":
					_spawn_guard(entry.pos)
				else:
					_spawn_enemy(entry.pos)

	if down_timer > 0.0:
		down_timer -= delta
		if down_timer <= 0.0:
			player.fighter.health = player.fighter.max_health
			player.fighter.stamina = player.fighter.stamina_max
			player.fighter.state = Fighter.State.IDLE
			player.alive = true
			hud.set_health(player.fighter.health, player.fighter.max_health)

	hud.set_health(player.fighter.health, player.fighter.max_health)
	hud.set_stamina(player.fighter.stamina, player.fighter.stamina_max)

	perf_timer -= delta
	if perf_timer > 0.0:
		return
	perf_timer = 0.5
	var fps := Engine.get_frames_per_second()
	var mem_mb := OS.get_static_memory_usage() / 1048576.0
	var video_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var lock_txt := "LOCK ON" if locked != null else ""
	debug_label.text = "FPS %d   MEM %.1f MB   VRAM %.1f MB   %s" % [fps, mem_mb, video_mb, lock_txt]


func _physics_process(_delta: float) -> void:
	player.move_input = move_vector
	player.camera_yaw = camera_rig.yaw
	if jump_queued:
		jump_queued = false
		player.jump()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				jump_queued = true
			KEY_J:
				_attack("light")
			KEY_K:
				_attack("heavy")
			KEY_L:
				player.dodge()
			KEY_F:
				_toggle_lock()


func _handle_touch(event: InputEventScreenTouch) -> void:
	if hud.has_method("button_at") and hud.button_at(event.position):
		return
	var viewport_width := get_viewport().get_visible_rect().size.x
	if event.pressed:
		if event.position.x < viewport_width * 0.5 and stick_touch == -1:
			stick_touch = event.index
			stick_center = event.position
			move_vector = Vector2.ZERO
			hud.set_stick(stick_center, Vector2.ZERO, true)
		elif camera_touch == -1:
			camera_touch = event.index
			camera_last = event.position
	else:
		if event.index == stick_touch:
			stick_touch = -1
			move_vector = Vector2.ZERO
			hud.set_stick(Vector2.ZERO, Vector2.ZERO, false)
		elif event.index == camera_touch:
			camera_touch = -1


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == stick_touch:
		var offset := event.position - stick_center
		if offset.length() > STICK_RADIUS:
			offset = offset.normalized() * STICK_RADIUS
		move_vector = offset / STICK_RADIUS
		hud.set_stick(stick_center, offset, true)
	elif event.index == camera_touch:
		var delta := event.position - camera_last
		camera_last = event.position
		camera_rig.rotate_camera(delta)
