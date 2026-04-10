extends Node2D
class_name UIWorld

var lsg_open : bool = false

@onready var button_toboard : Button = $UI/CanvasLayer/ButtonToBoard
@onready var label_text : Label = $UI/CanvasLayerSceneWorld/Control/PanelContainer/LabelText

# NUEVO
@onready var dialogue: Dialogue = Dialogue.new()

func _ready() -> void:
	button_toboard.pressed.connect(button_to_board)
	
	# Añadir dialogue como hijo
	add_child(dialogue)
	
	# Conectar señales del Dialogue
	dialogue.nodo_cambiado.connect(_mostrar_nodo)
	dialogue.dialogo_terminado.connect(_on_dialogo_terminado)
	
	# Conectar API
	apiClient.json_recibido.connect(_on_json_recibido)
	apiClient.get_json("pruebaES.json")


func _on_json_recibido(data: Dictionary) -> void:
	dialogue.iniciar(data)


func _mostrar_nodo(nodo: Dictionary) -> void:
	var texto = nodo.get("texto", "")
	var tipo = nodo.get("tipo", "")
	var personaje = nodo.get("personaje", "")
	var emocion = nodo.get("emocion", "")
	
	# Mostrar texto
	match tipo:
		"dialogo":
			label_text.text = "%s: %s" % [personaje, texto]
		
		"pensamiento":
			label_text.text = "%s (pensando): %s" % [personaje, texto]
		
		"narracion":
			label_text.text = texto
	
	# 🎭 EMOCIONES (placeholder)
	print("Emoción:", emocion)
	
	# 🔊 SONIDO
	if nodo.get("sonido") != null:
		print("Reproducir sonido:", nodo["sonido"])
	
	# 🖼️ (opcional futuro)
	# cambiar fondo si agregas campo


func _input(event):
	# ENTER / espacio (acción estándar)
	if event.is_action_pressed("ui_accept"):
		dialogue.avanzar()
	
	# CLICK izquierdo
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			dialogue.avanzar()


func _on_dialogo_terminado():
	print("Diálogo terminado")


func button_to_board():
	get_tree().change_scene_to_file("res://UI/Board/UIBoard.tscn")
