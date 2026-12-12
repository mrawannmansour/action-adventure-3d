extends Node3D

const DISTANCE := 5.2
const HEIGHT := 1.6
const PITCH_MIN := -0.9
const PITCH_MAX := 0.35
const SENSITIVITY := 0.006

var target: Node3D
var yaw := 0.0
var pitch := -0.25

@onready var arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
	arm.spring_length = DISTANCE


func rotate_camera(delta: Vector2) -> void:
	yaw -= delta.x * SENSITIVITY
	pitch = clampf(pitch - delta.y * SENSITIVITY, PITCH_MIN, PITCH_MAX)


func _process(delta: float) -> void:
	if target == null:
		return
	var wanted := target.global_position + Vector3(0.0, HEIGHT, 0.0)
	global_position = global_position.lerp(wanted, clampf(delta * 8.0, 0.0, 1.0))
	rotation = Vector3(pitch, yaw, 0.0)
