extends Node2D
class_name UIScene

var lsg_open : bool = false

@onready var button_toboard : Button = $UI/CanvasLayer/ButtonToBoard
@onready var button_tomain : Button = $UI/CanvasLayer/ButtonToMain
@onready var book_view = $UI/CanvasLayer/BookView

# son los elementos que aparecen en dialogo, cuando se termina solo quedan texture_background
@onready var panel : PanelContainer = $UI/CanvasLayerSceneWorld/Control/PanelContainer
@onready var label_text : Label = $UI/CanvasLayerSceneWorld/Control/PanelContainer/LabelText
@onready var texture_character : TextureRect = $UI/CanvasLayerSceneWorld/Control/TextureRectCharacter
@onready var texture_background : TextureRect = $UI/CanvasLayerSceneWorld/Control/TextureRectBackground

# tengo botones que deberian de desaparecer en dialogo
@onready var canvas_action = $UI/CanvasLayer 

var dialogue

# ruta de png personaje
var ruta_characters = config.current_world_dir + "/Assets/Characters/"
var ruta_backgrounds = config.current_world_dir + "/Assets/Background/"

func _ready() -> void:
	button_toboard.pressed.connect(_button_to_board)
	button_tomain.pressed.connect(_button_to_main)
	label_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	
	Managernarrative.state_changed.connect(_on_state_changed)
	dialogue = Managernarrative.dialogue
	dialogue.nodo_cambiado.connect(_mostrar_nodo)
	
	
func _mostrar_nodo(nodo: Dictionary) -> void:
	var texto = nodo.get("texto", "")
	var tipo = nodo.get("tipo", "")
	var personaje = nodo.get("personaje", "")
	var emocion = nodo.get("emocion", "")
	
	set_background(dialogue.background_inicial)
	panel.visible = true
	texture_character.visible = true
	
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
	
	if dialogue and dialogue.activo:
		if event.is_action_pressed("ui_accept"):
			dialogue.avanzar()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			dialogue.avanzar()
	
			

func set_background(nombre: String) -> void:
	var ruta_bg = "%s%s.png" % [ruta_backgrounds, nombre]
	if ResourceLoader.exists(ruta_bg):
		texture_background.texture = load(ruta_bg)
	else:
		texture_background.texture = null
		push_warning("Background no encontrado: " + ruta_bg)

func _on_state_changed(state):
	match state:
		ManagerNarrative.State.IDLE:
			canvas_action.visible = true
			panel.visible = false
		
		ManagerNarrative.State.LOADING:
			canvas_action.visible = false
		
		ManagerNarrative.State.DIALOGUE:
			canvas_action.visible = false
			panel.visible = true
			set_background(dialogue.background_inicial)
		
		ManagerNarrative.State.REWARD:
			panel.visible = false
			canvas_action.visible = true

func _button_to_board():
	get_tree().change_scene_to_file("res://UI/Board/UIBoard.tscn")
	
func _button_to_main():
	get_tree().change_scene_to_file("res://UI/Main/Main.tscn")
