extends PanelContainer
class_name ModalStory

signal closed_modal()

@onready var btn_start_story : Button = %ButtonStartStory
@onready var btn_closed_modal : Button = %ButtonClosedModalStory
@onready var label_name_escena : Label = %LabelTitleScene
@onready var label_exp : Label = %LabelExpScene
@onready var label_coin : Label = %LabelCoinScene
@onready var label_reward : Label = $MarginContainer/VBoxContainer/LabelReward
@onready var slots: Array

var name_escena : String
var recompensas : Array[String]
var exp : float
var coin : float
var story_id : int
var scene_id : int

func _ready() -> void:
	btn_start_story.pressed.connect(_on_story)
	btn_closed_modal.pressed.connect(_closed_modal)
	slots = [%Reward1, %Reward2, %Reward3]
	ManagerApi.api_story.scene_dialogue_loaded.connect(_on_scene_dialogue)

'''Método que recibe la información desde StoryHub'''
func setup_modal(data: Dictionary):
	if data == null:
		# Caso error explícito
		label_name_escena.text = "Error al cargar la escena"
		label_exp.text = ""
		label_coin.text = ""
		btn_start_story.visible = false
		label_reward.text = ""
		btn_start_story.disabled = true
		btn_start_story.visible = false
		return

	if data.has("end_story") and data["end_story"] == true:
		# Caso fin de la historia
		name_escena = "FIN DE LA HISTORIA"
		label_name_escena.text = name_escena
		label_exp.text = ""
		label_coin.text = ""
		btn_start_story.visible = false
		label_reward.text = "Espere próximas actualizaciones"
		btn_start_story.disabled = false
		return
		
	print("rellenar la información del modal")
	name_escena = data["scene_name"]
	exp = data["exp"]
	coin = data["coins_required"]
	recompensas = data["rewards_id"]
	story_id = int(data["story_id"])
	scene_id = int(data["scene_id"])
	label_name_escena.text = name_escena
	label_exp.text = "+ EXP: " + str(exp)
	label_coin.text = "Condición: " + str(int(coin)) + " Coin"
	btn_start_story.text = "  COMENZAR +" + str(int(coin))
	label_reward.text = "Recompensas"
	# limpiar slots
	for slot in slots:
		slot.texture = null
		slot.visible = false # Ocultamos por defecto
	# rellenar iconos
	for i in range(recompensas.size()):
		if i < slots.size():
			_fill_slot(i, recompensas[i])
	btn_start_story.visible = true
	btn_start_story.disabled = false
	
func _fill_slot(index: int, item_id: String) -> void:
	var item_base = ManagerConfig.world_config.get_item_by_id(item_id)
	if item_base:
		slots[index].texture = item_base.get_item_icono()
		slots[index].visible = true
	
func _closed_modal():
	emit_signal("closed_modal")
	
func _on_story():
	if Manageruser.coin < coin:
		print("No cumples condiciones")
	else:
		if scene_id == -1:
			# Primera vez: pedir inicio con story_id
			ManagerApi.api_story.get_start(story_id)
		else:
			# Continuar: pedir siguiente escena con scene_id
			print("buscar siguiente historia")
			ManagerApi.api_story.get_next(scene_id)

func _on_scene_dialogue(data: Dictionary, ok: bool):
	if ok:
		Managernarrative.current_dialogue = data
		get_tree().change_scene_to_file("res://ui/scene/UIScene.tscn")
	else:
		print("No hay datos de escena:", data)

func show_loading():
	# Mostrar un mensaje genérico de carga
	label_name_escena.text = "Cargando..."
	label_reward.text = ""
	label_exp.text = ""
	label_coin.text = ""
	btn_start_story.visible = false
	# Limpiar y ocultar slots de recompensas
	for slot in slots:
		slot.texture = null
		slot.visible = false
	# Deshabilitar el botón de inicio para evitar interacción
	btn_start_story.disabled = true
	
func show_error():
	label_name_escena.text = "Error al cargar la escena"
	label_exp.text = ""
	label_coin.text = ""
	btn_start_story.visible = false
	# Limpiar y ocultar slots de recompensas
	for slot in slots:
		slot.texture = null
		slot.visible = false
	# Deshabilitar el botón de inicio para evitar interacción
	btn_start_story.disabled = true

func hide_loading():
	# Restaurar el estado normal del modal
	btn_start_story.disabled = false
	label_name_escena.text = ""
	label_exp.text = ""
	label_coin.text = ""
