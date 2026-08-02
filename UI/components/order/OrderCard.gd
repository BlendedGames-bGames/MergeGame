extends Control
class_name OrderCard

signal order_completed(data: OrderData)
signal open_modal_item(item : ItemBase)
signal closed_modal_item()

var current_data: OrderData

# Referencias a los nodos según la jerarquía que armamos
@onready var character_portrait : TextureRect = %TextureOrderCharacter
var character_id : String = ""
@onready var label_reward : Label = %LabelRewardCoin
@onready var btn_deliver : Button = %ButtonCompleteOrder
@onready var slots : Array
var items = [] # se guardan los items que llegan

func _ready():
	slots = [
		$VBoxContainer/PanelItems/HBoxContainer/BtnItem1,
		$VBoxContainer/PanelItems/HBoxContainer/BtnItem2,
		$VBoxContainer/PanelItems/HBoxContainer/BtnItem3,
	]
	
	btn_deliver.pressed.connect(_on_deliver_pressed)
	character_portrait.stretch_mode = TextureRect.STRETCH_SCALE

func load_order(data: OrderData) -> void:
	current_data = data
	if current_data.customer_texture and character_portrait:
		character_portrait.texture = current_data.customer_texture
		character_id = current_data.customer_id
		
	if label_reward:
		label_reward.text = str(current_data.reward_coins)
	
	# limpiar slots
	for slot in slots:
		slot.icon = null
		slot.visible = true
		
	items.clear()
	
	# rellenar iconos
	for i in range(current_data.items_required.size()):
		if i < slots.size():
			_fill_slot(i, current_data.items_required[i])
			
	check_availability()

'''Método para rellenar el icono'''
func _fill_slot(index: int, item_id: String) -> void:
	var item_base = ManagerGrids.get_item_from_config(item_id)
	if item_base:
		slots[index].icon = item_base.get_item_icono()
		slots[index].visible = true
		items.append(item_base)

		# Conectar el botón al abrir modal
		slots[index].pressed.connect(func():
			_open_modal_info_item(item_base))

func _open_modal_info_item(item_base : ItemBase):
	emit_signal("open_modal_item", item_base)
	
func _closed_modal_info_item():
	emit_signal("closed_modal_item")

func check_availability() -> void:
	if not current_data: return
	# Llamamos a la función del ManagerGrids que creamos antes
	var can_deliver = ManagerGrids.has_required_items(current_data.items_required)
	# Feedback visual
	if btn_deliver:
		btn_deliver.visible = can_deliver
		btn_deliver.disabled = !can_deliver

	# Si no se puede entregar, se oscurece un poco la tarjeta
	modulate = Color.WHITE if can_deliver else Color(0.7, 0.7, 0.7)

func _on_deliver_pressed() -> void:
	# Se emite la señal para que el ScrollView y el ManagerOrder procesen el pago y el borrado
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/u_vdwj1c20kz-coin-collision-sound-342335.ogg"))
	_closed_modal_info_item()
	emit_signal("order_completed", current_data)
