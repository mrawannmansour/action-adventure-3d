extends Control

var joystick_center := Vector2.ZERO
var joystick_radius := 110.0
var knob_offset := Vector2.ZERO
var visible_joystick := false

@onready var base: ColorRect = $StickBase
@onready var knob: ColorRect = $StickKnob


func set_stick(center: Vector2, offset: Vector2, active: bool) -> void:
	visible_joystick = active
	base.visible = active
	knob.visible = active
	if not active:
		return
	base.position = center - Vector2(joystick_radius, joystick_radius)
	base.size = Vector2(joystick_radius, joystick_radius) * 2.0
	knob.position = center + offset - Vector2(34.0, 34.0)
	knob.size = Vector2(68.0, 68.0)
