extends Control
class_name OrderCard

signal order_completed(data: OrderData)

var current_data: OrderData

# Referencias a los nodos según la jerarquía que armamos
@onready var character_portrait : TextureRect = %TextureOrderCharacter
var character_id : String = ""
@onready var label_reward : Label = %LabelRewardCoin
@onready var btn_deliver : Button = %ButtonCompleteOrder
@onready var slots : Array[TextureRect]

func _ready():
	slots = [
		$VBoxContainer/PanelItems/HBoxContainer/TextureItem1,
		$VBoxContainer/PanelItems/HBoxContainer/TextureItem2,
		$VBoxContainer/PanelItems/HBoxContainer/TextureItem3
	]
	
	btn_deliver.pressed.connect(_on_deliver_pressed)
	character_portrait.stretch_mode = TextureRect.STRETCH_SCALE

func load_order(data: OrderData) -> void:
	current_data = data
	if current_data.customer_texture:
		character_portrait.texture = current_data.customer_texture
		character_id = current_data.customer_id
	label_reward.text = str(current_data.reward_coins)
	# limpiar slots
	for slot in slots:
		slot.texture = null
		
	# rellenar iconos
	for i in range(current_data.items_required.size()):
		if i < slots.size():
			_fill_slot(i, current_data.items_required[i])
			
		
	check_availability()

func _fill_slot(index: int, item_id: String) -> void:
	var item_base = ManagerGrids.get_item_from_config(item_id)
	if item_base:
		slots[index].texture = item_base.get_item_icono()
		slots[index].visible = true

func check_availability() -> void:
	if not current_data: return
	# Llamamos a la función del ManagerGrids que creamos antes
	var can_deliver = ManagerGrids.has_required_items(current_data.items_required)
	# Feedback visual
	btn_deliver.visible = can_deliver
	btn_deliver.disabled = !can_deliver
	# Si no se puede entregar, oscurecemos un poco la tarjeta
	modulate = Color.WHITE if can_deliver else Color(0.7, 0.7, 0.7)

func _on_deliver_pressed() -> void:
	# Emitimos la señal para que el ScrollView y el ManagerOrder procesen el pago y el borrado
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/u_vdwj1c20kz-coin-collision-sound-342335.ogg"))
	emit_signal("order_completed", current_data)
