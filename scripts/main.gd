extends Node

## Scène principale : assemble la forêt Kokiri, le personnage jouable au point d'apparition
## (balcon de la maison de Link) et les commandes tactiles Android.

@onready var kokiri_map: Node3D = $KokiriForest
@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $MobileControls


func _ready() -> void:
	var spawn := kokiri_map.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn != null:
		player.global_transform = spawn.global_transform
		if player.has_method("reset_camera"):
			player.reset_camera()

	hud.move_changed.connect(player.set_virtual_move)
	hud.jump_pressed.connect(player.trigger_jump)
	hud.roll_pressed.connect(player.trigger_roll)
	hud.action_pressed.connect(player.trigger_action)
	hud.camera_reset_pressed.connect(player.reset_camera)
	hud.camera_dragged.connect(func(d: Vector2): player.add_camera_orbit(d.x, d.y))

	player.prompt_changed.connect(hud.set_action_prompt)
	player.interaction_opened.connect(hud.show_dialog)
