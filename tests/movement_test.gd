extends SceneTree

var frames := 0
var scene: Node
var start_pos := Vector3.ZERO


func _initialize() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 20:
		start_pos = scene.player.global_position
		scene.move_vector = Vector2(0.0, -1.0)
	if frames == 60:
		var moved: Vector3 = scene.player.global_position - start_pos
		print("moved forward: ", snappedf(moved.z, 0.01), " (expect negative), x=", snappedf(moved.x, 0.01))
		scene.move_vector = Vector2(1.0, 0.0)
	if frames == 100:
		var moved2: Vector3 = scene.player.global_position - start_pos
		print("moved right: ", snappedf(moved2.x, 0.01), " (expect positive)")
		scene.move_vector = Vector2.ZERO
		scene.jump_queued = true
	if frames == 115:
		print("after jump vy=", snappedf(scene.player.velocity.y, 0.1), " y=", snappedf(scene.player.global_position.y, 0.01))
		print("camera yaw=", snappedf(scene.camera_rig.yaw, 0.01), " rig_pos=", scene.camera_rig.global_position.snapped(Vector3.ONE * 0.1))
		return true
	return false
