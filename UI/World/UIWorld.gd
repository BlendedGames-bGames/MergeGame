extends Node2D
class_name UIWorld

var lsg_open : bool = false

@onready var button_toboard : Button = $UI/CanvasLayer/ButtonToBoard
@onready var label_text : Label = $UI/CanvasLayerSceneWorld/Control/PanelContainer/LabelText
@onready var texture_character : TextureRect = $UI/CanvasLayerSceneWorld/Control/TextureRectCharacter
@onready var texture_background : TextureRect = $UI/CanvasLayerSceneWorld/Control/TextureRectBackground

@onready var dialogue: Dialogue = Dialogue.new()

# ruta de png personaje
var ruta_characters = "res://World/World1/Assets/Characters/"
var ruta_backgrounds = "res://World/World1/Assets/Background/"

func _ready() -> void:
	button_toboard.pressed.connect(button_to_board)
	label_text.autowrap_mode = TextServer.AUTOWRAP_WORD # activa el modo de ajuste de texto
	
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
	
	set_background(dialogue.background_inicial)
	
	# Mostrar texto
	match tipo:
		"dialogo":
			label_text.text = "%s\n %s" % [personaje, texto]
		
		"pensamiento":
			label_text.text = "%s\n (%s)" % [personaje, texto]
		
		"narracion":
			label_text.text = texto
	
	# 🎭 EMOCIONES (placeholder)
	print("Emoción:", emocion)
	
	# 🔊 SONIDO
	if nodo.get("sonido") != null:
		print("Reproducir sonido:", nodo["sonido"])
		
	# Personajes
	if personaje != "":
		var ruta = "%s%s.png" % [ruta_characters, personaje]
		var tex = load(ruta)
		if tex is Texture2D:
			texture_character.texture = tex
	else:
		texture_character.texture = null
		print("No se encontró la textura para:", personaje)
	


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
	set_background(dialogue.background_final)

func set_background(nombre: String) -> void:
	var ruta_bg = "%s%s.png" % [ruta_backgrounds, nombre]
	if ResourceLoader.exists(ruta_bg):
		texture_background.texture = load(ruta_bg)
	else:
		texture_background.texture = null
		push_warning("Background no encontrado: " + ruta_bg)

func button_to_board():
	get_tree().change_scene_to_file("res://UI/Board/UIBoard.tscn")
