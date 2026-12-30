extends CanvasLayer

## Interface tactile Android responsive inspirée d'Ocarina of Time :
## - Joystick virtuel à gauche
## - Zone de rotation caméra au toucher (glissement multi-touch)
## - Boutons contextuel (Action), Saut, Roulade et Recentrage caméra à droite
## - Boîte de dialogue sobre pour lire les panneaux et examiner les maisons

signal move_changed(direction: Vector2)
signal jump_pressed()
signal roll_pressed()
signal action_pressed()
signal camera_reset_pressed()
signal camera_dragged(delta_pos: Vector2)

@onready var joystick: Control = $Root/VirtualJoystick
@onready var cam_pad: Control = $Root/CameraTouchZone
@onready var btn_action: Button = $Root/ActionCluster/BtnAction
@onready var btn_jump: Button = $Root/ActionCluster/BtnJump
@onready var btn_roll: Button = $Root/ActionCluster/BtnRoll
@onready var btn_cam_reset: Button = $Root/BtnCamReset
@onready var dialog_panel: PanelContainer = $Root/DialogPanel
@onready var dialog_title: Label = $Root/DialogPanel/Margin/VBox/TitleLabel
@onready var dialog_body: Label = $Root/DialogPanel/Margin/VBox/BodyLabel
@onready var dialog_close: Button = $Root/DialogPanel/Margin/VBox/CloseBtn

var _cam_touch_index: int = -1


func _ready() -> void:
	joystick.value_changed.connect(func(v: Vector2): move_changed.emit(v))
	btn_jump.pressed.connect(func(): jump_pressed.emit())
	btn_roll.pressed.connect(func(): roll_pressed.emit())
	btn_action.pressed.connect(func(): action_pressed.emit())
	btn_cam_reset.pressed.connect(func(): camera_reset_pressed.emit())
	dialog_close.pressed.connect(hide_dialog)

	cam_pad.gui_input.connect(_on_cam_pad_input)
	dialog_panel.visible = false
	set_action_prompt("")


func set_action_prompt(label_text: String) -> void:
	if label_text.is_empty():
		btn_action.text = "Action"
		btn_action.modulate = Color(1.0, 1.0, 1.0, 0.52)
	else:
		btn_action.text = label_text
		btn_action.modulate = Color(1.0, 0.96, 0.72, 1.0)


func show_dialog(title: String, message: String) -> void:
	dialog_title.text = title
	dialog_body.text = message
	dialog_panel.visible = true


func hide_dialog() -> void:
	dialog_panel.visible = false


func _on_cam_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _cam_touch_index == -1:
			_cam_touch_index = st.index
		elif not st.pressed and st.index == _cam_touch_index:
			_cam_touch_index = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _cam_touch_index:
			camera_dragged.emit(sd.relative)
