extends Node

## Gestionnaire léger de LOD et visibilité progressive pour Google Pixel 4a / Android.
## Ajuste dynamiquement la portée de rendu en fonction des performances mesurées.

@export var target_fps: int = 36
@export var min_scale: float = 0.65
@export var max_scale: float = 1.0

var _current_scale: float = 1.0
var _timer: float = 0.0


func _ready() -> void:
	if OS.has_feature("mobile"):
		# Profil de départ prudent pour Adreno 618 (Pixel 4a)
		_current_scale = 0.85
		get_viewport().scaling_3d_scale = _current_scale


func _process(delta: float) -> void:
	if not OS.has_feature("mobile"):
		return
	_timer += delta
	if _timer < 2.5:
		return
	_timer = 0.0

	var fps := Engine.get_frames_per_second()
	if fps < target_fps - 4 and _current_scale > min_scale:
		_current_scale = maxf(min_scale, _current_scale - 0.08)
		get_viewport().scaling_3d_scale = _current_scale
	elif fps > target_fps + 14 and _current_scale < max_scale:
		_current_scale = minf(max_scale, _current_scale + 0.05)
		get_viewport().scaling_3d_scale = _current_scale
