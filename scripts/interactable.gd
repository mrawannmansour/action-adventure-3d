class_name Interactable
extends Area3D

## One system for every interactable: door, device, recording, resource.
## The prompt and the context button are driven by the player's nearest target.

enum Kind { DOOR, DEVICE, RECORDING, RESOURCE }

@export var kind: int = Kind.DEVICE
@export var title := "Device"
@export var locked := false
@export var required_power := false

var used := false
var powered := false
var open := false
var message := ""

signal interacted(source: Interactable, text: String)


func _ready() -> void:
	add_to_group("interactables")
	collision_layer = 8
	collision_mask = 2
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.6
	shape.shape = sphere
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(_body: Node) -> void:
	pass


func _on_body_exited(_body: Node) -> void:
	pass


func prompt() -> String:
	if used and kind == Kind.RESOURCE:
		return ""
	match kind:
		Kind.DOOR:
			return ("Close" if open else "Open") + " " + title
		Kind.DEVICE:
			return ("Turn off " if powered else "Activate ") + title
		Kind.RECORDING:
			return "Play " + title
		Kind.RESOURCE:
			return "Take " + title
	return title


func can_interact() -> bool:
	if used and kind == Kind.RESOURCE:
		return false
	if locked:
		return false
	if required_power and not powered:
		return false
	return true


func interact() -> String:
	if not can_interact():
		message = "Locked: " + title
		interacted.emit(self, message)
		return message
	match kind:
		Kind.DOOR:
			open = not open
			message = ("Opened " if open else "Closed ") + title
		Kind.DEVICE:
			powered = not powered
			message = title + (" online" if powered else " offline")
		Kind.RECORDING:
			used = true
			message = "Log: " + title
		Kind.RESOURCE:
			used = true
			message = "Picked up " + title
			visible = false
	interacted.emit(self, message)
	return message
