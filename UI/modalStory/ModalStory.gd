extends PanelContainer
class_name ModalStory

signal closed_modal()

@onready var btn_start_story : Button = %ButtonStartStory
@onready var btn_closed_modal : Button = %ButtonClosedModalStory
@onready var label_name_escena : Label = %LabelTitleScene
@onready var label_exp : Label = %LabelExpScene
@onready var label_coin : Label = %LabelCoinScene
@onready var slots: Array

var apiStory : ApiStory
var name_escena : String
var recompensas : Array[String]
var exp : float
var coin : float
var story_id : int
var scene_id : int

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
	btn_start_story.pressed.connect(_on_story)
	btn_closed_modal.pressed.connect(_closed_modal)
	
	slots = [
		$MarginContainer/VBoxContainer/HBoxContainer/slot1,
		$MarginContainer/VBoxContainer/HBoxContainer/slot2,
		$MarginContainer/VBoxContainer/HBoxContainer/slot3
	]
	
	apiStory = ApiStory.new()
	add_child(apiStory)
	apiStory.scene_dialogue_loaded.connect(_on_scene_dialogue)

'''Método que recibe la información desde StoryHub'''
func setup_modal(data: Dictionary):
	name_escena = data["scene_name"]
	exp = data["exp"]
	coin = data["coins_required"]
	recompensas = data["rewards_id"]
	story_id = int(data["story_id"])
	scene_id = int(data["scene_id"])
	
	label_name_escena.text = name_escena
	label_exp.text = str(exp)
	label_coin.text = str(coin)
	
	# limpiar slots
	for slot in slots:
		slot.texture = null
		slot.visible = false # Ocultamos por defecto
	
	# rellenar iconos
	for i in range(recompensas.size()):
		if i < slots.size():
			_fill_slot(i, recompensas[i])
	
	print("setear modal")
	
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
			print("buscar dialogo con story")
			# Primera vez: pedir inicio con story_id
			apiStory.get_start(story_id)
		else:
			print("buscar dialogo con scene")
			# Continuar: pedir siguiente escena con scene_id
			apiStory.get_next(scene_id)

func _on_scene_dialogue(data: Dictionary, ok: bool):
	if ok:
		Managernarrative.current_dialogue = data
		get_tree().change_scene_to_file("res://ui/scene/UIScene.tscn")
		
		
	else:
		print("No hay datos de escena:", data)
