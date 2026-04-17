extends PanelContainer
class_name PanelStories


@onready var button_story : Button = $MarginContainer/VBoxContainer/ButtonStory
@onready var label_name_escena : Label = $MarginContainer/VBoxContainer/LabelTitle
@onready var label_exp : Label = $MarginContainer/VBoxContainer/LabelExp
@onready var label_coin : Label = $MarginContainer/VBoxContainer/LabelCoin

@onready var slots_recompensas : Array

var name_escena : String
var recompensas : Array[String]
var exp : float
var coin : int

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
	button_story.pressed.connect(_on_story)
	
	slots_recompensas = [
		$MarginContainer/VBoxContainer/HBoxContainer/slot1,
		$MarginContainer/VBoxContainer/HBoxContainer/slot2,
		$MarginContainer/VBoxContainer/HBoxContainer/slot3
	]

func _on_story():
	if Manageruser.get_coin() >= coin:
		Managernarrative.start_scene({
			"nombre_archivo": name_escena,
			"recompensas": recompensas,
			"experiencia": exp,
			"costo_coin": coin
		})
	else:
		print("No cumples condiciones")
	
	
func load_panel(escena: SceneData):
	name_escena = escena.nombre_archivo
	recompensas = escena.recompensas
	exp = escena.experiencia
	coin = escena.costo_coin
	
	label_name_escena.text = name_escena
	label_exp.text = "EXP: " + str(exp)
	label_coin.text = "Condición: " + str(coin) + " Coin"
	
	# limpiar primero
	for slot in slots_recompensas:
		slot.texture = null

	# luego asignar
	for i in range(min(recompensas.size(), slots_recompensas.size())):
		var base_item = Managergrids.get_item_from_config(recompensas[i]) # buscar item según id
		if base_item != null:
			slots_recompensas[i].texture = base_item.get_item_icono()
	
