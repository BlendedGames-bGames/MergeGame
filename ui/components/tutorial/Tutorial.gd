extends Control
class_name Tutorial

@onready var texture_izq : TextureRect = $PanelContainer/VBoxContainer/HBoxContainerImgs/izquierda
@onready var texture_der : TextureRect = $PanelContainer/VBoxContainer/HBoxContainerImgs/derecha

@onready var btn_anterior : Button = $PanelContainer/VBoxContainer/HBoxContainerButtons/ButtonLeft
@onready var btn_siguiente : Button = $PanelContainer/VBoxContainer/HBoxContainerButtons/ButtonRight

@onready var btn_closed : Button = %ButtonClosedTutorial

var img = {}
var current_index : int = 1
var max_index : int = 22

func _ready() -> void:
	# Generar el diccionario dinámicamente
	for i in range(1, max_index + 1):
		img[str(i)] = "res://assets/images/tutorial/%d.png" % i
	
	btn_anterior.visible = false
	btn_siguiente.scale.x = -1
	_update_images()

	btn_anterior.pressed.connect(_on_anterior_pressed)
	btn_siguiente.pressed.connect(_on_siguiente_pressed)
	
	btn_closed.pressed.connect(_close_tutorial)


func _update_images() -> void:
	# Mostrar imagen izquierda
	texture_izq.texture = load(img[str(current_index)])

	# Mostrar imagen derecha si existe
	if current_index + 1 <= max_index:
		texture_der.texture = load(img[str(current_index + 1)])
		texture_der.visible = true
	else:
		texture_der.visible = false

	# Controlar visibilidad de botones
	btn_anterior.visible = current_index > 1
	btn_siguiente.visible = current_index + 1 < max_index


func _on_anterior_pressed() -> void:
	current_index = max(current_index - 2, 1)
	_update_images()


func _on_siguiente_pressed() -> void:
	if current_index + 2 <= max_index:
		current_index += 2
	_update_images()

func _close_tutorial():
	self.visible = false
