extends Control

## Joystick virtuel multi-touch réactif pour Android (Google Pixel 4a et toutes résolutions).
## Suit son propre index tactile afin de permettre la rotation caméra simultanée.

signal value_changed(direction: Vector2)

@export var max_radius: float = 68.0
@export var deadzone: float = 0.12

var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _current_value: Vector2 = Vector2.ZERO
var _mouse_dragging: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func get_value() -> Vector2:
	return _current_value


func _center() -> Vector2:
	return size * 0.5


func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _center()
	var dist := delta.length()
	var r := minf(max_radius, minf(size.x, size.y) * 0.42)
	if dist > r:
		delta = delta.normalized() * r
	_knob_offset = delta
	var raw := delta / maxf(r, 1.0)
	if raw.length() < deadzone:
		_current_value = Vector2.ZERO
	else:
		_current_value = raw.normalized() * clampf((raw.length() - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	value_changed.emit(_current_value)
	queue_redraw()


func _release() -> void:
	_touch_index = -1
	_mouse_dragging = false
	_knob_offset = Vector2.ZERO
	_current_value = Vector2.ZERO
	value_changed.emit(Vector2.ZERO)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			_touch_index = st.index
			_origin = _center()
			_update_knob(st.position)
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_knob(sd.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_dragging = true
				_update_knob(mb.position)
			else:
				_release()
			accept_event()
	elif event is InputEventMouseMotion and _mouse_dragging:
		_update_knob((event as InputEventMouseMotion).position)
		accept_event()


func _draw() -> void:
	var c := _center()
	var outer_r := minf(max_radius, minf(size.x, size.y) * 0.42)
	var knob_r := outer_r * 0.42

	# Anneau extérieur translucide vert forêt / or doux
	draw_circle(c, outer_r, Color(0.08, 0.19, 0.11, 0.36))
	draw_arc(c, outer_r, 0.0, TAU, 36, Color(0.84, 0.77, 0.45, 0.65), 3.0, true)
	draw_arc(c, outer_r * 0.55, 0.0, TAU, 24, Color(0.62, 0.84, 0.54, 0.25), 1.5, true)

	# Stick central
	var knob_pos := c + _knob_offset
	draw_circle(knob_pos + Vector2(0, 3), knob_r, Color(0.0, 0.0, 0.0, 0.25))
	var knob_col := Color(0.24, 0.62, 0.30, 0.84) if _current_value.length() > 0.05 else Color(0.22, 0.46, 0.26, 0.72)
	draw_circle(knob_pos, knob_r, knob_col)
	draw_arc(knob_pos, knob_r, 0.0, TAU, 24, Color(0.95, 0.86, 0.48, 0.85), 2.5, true)
