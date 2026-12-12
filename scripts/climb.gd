class_name ClimbController
extends RefCounted

## Ledge detection and climb as pure logic plus a couple of physics queries.
## The player asks for a probe each frame while holding forward against a wall.

const MAX_LEDGE_HEIGHT := 2.1
const MIN_LEDGE_HEIGHT := 0.55
const CLIMB_TIME := 0.55

var active := false
var progress := 0.0
var start_pos := Vector3.ZERO
var target_pos := Vector3.ZERO
var cooldown := 0.0


func can_start() -> bool:
	return not active and cooldown <= 0.0


## Returns the ledge landing point, or null when there is no valid ledge.
static func find_ledge(space: PhysicsDirectSpaceState3D, from: Vector3, facing: Vector3, body: RID) -> Variant:
	var fwd := Vector3(facing.x, 0.0, facing.z)
	if fwd.length() < 0.01:
		return null
	fwd = fwd.normalized()

	var wall_query := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.9, 0), from + Vector3(0, 0.9, 0) + fwd * 0.9)
	wall_query.exclude = [body]
	wall_query.collision_mask = 1
	var wall := space.intersect_ray(wall_query)
	if wall.is_empty():
		return null

	var probe_base: Vector3 = wall.position + fwd * 0.35
	var top_query := PhysicsRayQueryParameters3D.create(probe_base + Vector3(0, MAX_LEDGE_HEIGHT, 0), probe_base + Vector3(0, -0.6, 0))
	top_query.exclude = [body]
	top_query.collision_mask = 1
	var top := space.intersect_ray(top_query)
	if top.is_empty():
		return null

	var height: float = top.position.y - from.y
	if height < MIN_LEDGE_HEIGHT or height > MAX_LEDGE_HEIGHT:
		return null

	var normal: Vector3 = top.normal
	if normal.y < 0.7:
		return null

	var clear_query := PhysicsRayQueryParameters3D.create(top.position + Vector3(0, 0.6, 0), top.position + Vector3(0, 1.8, 0))
	clear_query.exclude = [body]
	clear_query.collision_mask = 1
	if not space.intersect_ray(clear_query).is_empty():
		return null

	return top.position + Vector3(0, 0.05, 0) + fwd * 0.25


func start(from: Vector3, landing: Vector3) -> void:
	active = true
	progress = 0.0
	start_pos = from
	target_pos = landing


func tick(delta: float) -> Dictionary:
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)
	if not active:
		return {}
	progress += delta / CLIMB_TIME
	var t := clampf(progress, 0.0, 1.0)
	var pos := start_pos.lerp(target_pos, t)
	if t >= 1.0:
		active = false
		cooldown = 0.25
		return {"done": true, "position": target_pos}
	return {"position": pos, "done": false}


func cancel() -> void:
	if active:
		active = false
		cooldown = 0.2
