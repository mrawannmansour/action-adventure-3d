extends SceneTree

var fails := 0
var scene: Node
var frames := 0


func check(label: String, cond: bool) -> void:
	if cond:
		print("PASS  ", label)
	else:
		fails += 1
		print("FAIL  ", label)


func _initialize() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)


func _find(title: String) -> Interactable:
	for node in get_nodes_in_group("interactables"):
		if node is Interactable and node.title == title:
			return node
	return null


func _process(_delta: float) -> bool:
	frames += 1
	if frames != 4:
		return false

	var device := _find("Power Box")
	var door := _find("Bulkhead Door")
	var log_node := _find("Survivor Log")
	var kit := _find("Med Kit")
	check("device exists", device != null)
	check("door exists", door != null)
	check("recording exists", log_node != null)
	check("resource exists", kit != null)

	check("door starts locked by power", not door.can_interact())
	check("locked door refuses interaction", door.interact().begins_with("Locked"))

	# Walk the player to the device and use it.
	scene.player.global_position = device.global_position + Vector3(0, 0.1, 1.6)
	scene.player.mesh_root.rotation.y = 0.0
	scene._update_focus()
	check("focus picks the device", scene.focus_target == device)
	check("prompt names the device", device.prompt().contains("Power Box"))
	scene._use_focus()
	check("device powers on", device.powered)
	check("door is unlocked by the device", door.powered and door.can_interact())

	var opened: String = door.interact()
	check("door opens", door.open and opened.begins_with("Opened"))

	# Recording and resource.
	log_node.interact()
	check("recording is consumed", log_node.used)
	kit.interact()
	check("resource is taken once", kit.used and not kit.can_interact())

	# Climb probe at the ledge wall.
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var from := Vector3(0, 0.05, -20.4)
	var landing = ClimbController.find_ledge(space, from, Vector3(0, 0, -1), scene.player.get_rid())
	check("ledge detected on the climbable wall", landing != null)
	if landing != null:
		check("ledge lands above the player", landing.y > from.y + 0.5)
		var climb := ClimbController.new()
		climb.start(from, landing)
		var mid := climb.tick(0.2)
		check("climb moves the player", mid.has("position") and mid.position.y > from.y)
		var done := climb.tick(0.5)
		check("climb finishes at the ledge", bool(done.get("done", false)))

	var no_ledge = ClimbController.find_ledge(space, Vector3(0, 0.05, -6), Vector3(0, 0, -1), scene.player.get_rid())
	check("no false ledge on flat ground", no_ledge == null)

	print("---- fails: ", fails, " ----")
	quit(1 if fails > 0 else 0)
	return true
