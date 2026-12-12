extends Node3D

const STICK_RADIUS := 110.0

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


func _ready() -> void:
	camera_rig.target = player
	jump_button.button_down.connect(_on_jump_pressed)
	debug_label.text = "foundation build"
	set_process(true)


func _on_jump_pressed() -> void:
	jump_queued = true


var perf_timer := 0.0


func _process(delta: float) -> void:
	perf_timer -= delta
	if perf_timer > 0.0:
		return
	perf_timer = 0.5
	var fps := Engine.get_frames_per_second()
	var mem_mb := OS.get_static_memory_usage() / 1048576.0
	var video_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	debug_label.text = "FPS %d   MEM %.1f MB   VRAM %.1f MB" % [fps, mem_mb, video_mb]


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


func _handle_touch(event: InputEventScreenTouch) -> void:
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
