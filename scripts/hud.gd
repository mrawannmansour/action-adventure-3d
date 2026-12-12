extends Control

var joystick_center := Vector2.ZERO
var joystick_radius := 110.0
var knob_offset := Vector2.ZERO
var visible_joystick := false

var buttons := {}

@onready var base: ColorRect = $StickBase
@onready var knob: ColorRect = $StickKnob
@onready var debug_label: Label = $DebugLabel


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


func _make_button(text: String, size: float) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.12, 0.55)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(size * 0.5))
	b.add_theme_stylebox_override("normal", sb)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.35, 0.55, 0.85, 0.75)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_font_size_override("font_size", int(size * 0.24))
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	return b


## Combat buttons sit on the lower right, in two rows, clear of the camera-drag area.
func build_combat_buttons() -> Dictionary:
	var layout := [
		["attack", "HIT", 110.0, Vector2(-320.0, -130.0)],
		["heavy", "HEAVY", 96.0, Vector2(-420.0, -160.0)],
		["dodge", "DODGE", 96.0, Vector2(-166.0, -270.0)],
		["block", "BLOCK", 96.0, Vector2(-290.0, -280.0)],
		["lock", "LOCK", 80.0, Vector2(-400.0, -290.0)],
		["use", "USE", 104.0, Vector2(-390.0, -120.0)],
	]
	for entry in layout:
		var key: String = entry[0]
		var label: String = entry[1]
		var size: float = entry[2]
		var offset: Vector2 = entry[3]
		var b := _make_button(label, size)
		b.name = key.capitalize() + "Button"
		add_child(b)
		b.anchor_left = 1.0
		b.anchor_top = 1.0
		b.anchor_right = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = offset.x
		b.offset_top = offset.y
		b.offset_right = offset.x + size
		b.offset_bottom = offset.y + size
		buttons[key] = b
	return buttons


func set_prompt(text: String) -> void:
	var b: Button = buttons.get("use", null)
	if b == null:
		return
	b.visible = text != ""
	if text != "":
		b.text = text


func show_toast(text: String) -> void:
	var label: Label = buttons.get("toast_label", null)
	if label == null:
		label = Label.new()
		label.name = "ToastLabel"
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(1, 1, 0.85, 0.95))
		add_child(label)
		label.anchor_left = 0.5
		label.anchor_top = 1.0
		label.offset_left = -260.0
		label.offset_top = -110.0
		buttons["toast_label"] = label
	label.text = text


func clear_toast() -> void:
	var label: Label = buttons.get("toast_label", null)
	if label != null:
		label.text = ""


func set_health(current: float, maximum: float) -> void:
	var bar: Label = buttons.get("health_label", null)
	if bar == null:
		bar = Label.new()
		bar.name = "HealthLabel"
		bar.add_theme_font_size_override("font_size", 26)
		bar.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		add_child(bar)
		bar.anchor_left = 0.0
		bar.anchor_top = 0.0
		bar.offset_left = 28.0
		bar.offset_top = 52.0
		buttons["health_label"] = bar
	bar.text = "HP %d / %d" % [int(round(current)), int(round(maximum))]


func set_stamina(current: float, maximum: float) -> void:
	var bar: Label = buttons.get("stamina_label", null)
	if bar == null:
		bar = Label.new()
		bar.name = "StaminaLabel"
		bar.add_theme_font_size_override("font_size", 22)
		bar.add_theme_color_override("font_color", Color(0.7, 0.9, 1, 0.9))
		add_child(bar)
		bar.anchor_left = 0.0
		bar.anchor_top = 0.0
		bar.offset_left = 28.0
		bar.offset_top = 88.0
		buttons["stamina_label"] = bar
	var filled := int(round(20.0 * clampf(current / maxf(maximum, 1.0), 0.0, 1.0)))
	bar.text = "STA " + "#".repeat(filled) + "-".repeat(20 - filled)


func set_kills(count: int) -> void:
	var bar: Label = buttons.get("kill_label", null)
	if bar == null:
		bar = Label.new()
		bar.name = "KillLabel"
		bar.add_theme_font_size_override("font_size", 26)
		bar.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
		add_child(bar)
		bar.anchor_left = 0.5
		bar.anchor_top = 0.0
		bar.offset_left = -60.0
		bar.offset_top = 28.0
		buttons["kill_label"] = bar
	bar.text = "KILLS %d" % count


func button_at(pos: Vector2) -> bool:
	for key in buttons:
		var b = buttons[key]
		if b is Button and b.visible and b.get_global_rect().has_point(pos):
			return true
	return false
