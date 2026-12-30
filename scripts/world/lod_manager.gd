extends Node

## Gestionnaire léger de résolution adaptative compatible GL Compatibility (Godot 4.3-4.8).
## Ne modifie pas le framebuffer pendant l'initialisation EGL afin d'éviter tout crash Android.

@export var target_fps: int = 36
@export var min_scale: float = 0.72
@export var max_scale: float = 1.0

var _current_scale: float = 1.0
var _warmup_timer: float = 3.0
var _check_timer: float = 0.0
var _scaling_ready: bool = false


func _ready() -> void:
	if not OS.has_feature("mobile"):
		set_process(false)


func _process(delta: float) -> void:
	if not _scaling_ready:
		_warmup_timer -= delta
		if _warmup_timer <= 0.0:
			var vp := get_viewport()
			if vp != null:
				vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				_current_scale = 0.90
				vp.scaling_3d_scale = _current_scale
			_scaling_ready = true
		return

	_check_timer += delta
	if _check_timer < 2.5:
		return
	_check_timer = 0.0

	var fps := Engine.get_frames_per_second()
	var vp := get_viewport()
	if vp == null:
		return

	if fps < target_fps - 5 and _current_scale > min_scale:
		_current_scale = maxf(min_scale, _current_scale - 0.07)
		vp.scaling_3d_scale = _current_scale
	elif fps > target_fps + 14 and _current_scale < max_scale:
		_current_scale = minf(max_scale, _current_scale + 0.05)
		vp.scaling_3d_scale = _current_scale
