class_name Interactable
extends Area3D

## Composant d'interaction contextuelle détecté par le joueur (panneaux, portes, points d'observation).

signal interacted(interactor: Node)

@export var prompt_text: String = "Examiner"
@export var title_text: String = "Forêt Kokiri"
@export_multiline var message_text: String = "Une brise douce traverse la clairière."
@export var one_shot: bool = false

var _used: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
	if not is_in_group("interactables"):
		add_to_group("interactables")


func can_interact() -> bool:
	return not (one_shot and _used)


func trigger_interaction(interactor: Node) -> void:
	if not can_interact():
		return
	_used = true
	interacted.emit(interactor)
