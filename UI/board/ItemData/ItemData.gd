extends Control
class_name ItemData

# Señales
signal grid_updated
signal update_label_coin()
signal item_sold(slot_index : int)
signal open_modal_info(item: ItemBase)
signal closed_modal_info()

# Otras variables
var last_item_selected : ItemBase
var last_slot_selected : Slot
var is_open : bool = false

# Referencias de nodos
@onready var label_item_name : Label = %LabelItemNameItemData
@onready var label_description : Label = %LabelDescriptionItemData
@onready var btn_sold : Button = %ButtonSoldItemData
@onready var label_time_item : Label = %LabelTimeGeneratorItemData
@onready var timer : Timer = $Timer
@onready var panel_name_item : PanelContainer = $PanelContainerNameItem
@onready var vboxcontainer_sold : VBoxContainer = $PanelContainerItem/MarginContainer/HBoxContainer/VBoxContainer
@onready var hbonxcontainer_info : HBoxContainer = $PanelContainerItem/MarginContainer/HBoxContainer
@onready var btn_modal_info_item : Button = %ButtonModalInfoItem

func _ready():
	timer.timeout.connect(_on_timer_timeout)
	btn_modal_info_item.pressed.connect(_open_modal_info_item)
	
'''Método para mostrar información del item'''
func show_item(item: ItemBase, slot: Slot) -> void:
	if item == null: # se oculta todo
		panel_name_item.visible = false
		label_description.text = "Seleccione un item para obtener más información"
		vboxcontainer_sold.visible = false
		label_time_item.visible = false
		return
	
	last_item_selected = item
	last_slot_selected = slot
	
	panel_name_item.visible = true
	label_item_name.text = item.nombre + " (LV" + str(item.nivel) + ")"
	label_time_item.text = ""
	
	hbonxcontainer_info.alignment = BoxContainer.ALIGNMENT_BEGIN
	label_description.add_theme_font_size_override("font_size", 16)
	
	# habilitar botón de vender
	if last_item_selected.is_item_generator() or last_item_selected is LimitedGenerator \
	or last_item_selected is ItemModifier or last_item_selected.bloqueado != false or \
	last_item_selected.bloqueado_completo != false or last_item_selected.get_item_tipo() == "energy":
		vboxcontainer_sold.visible = false
	
	else:
		var precio = last_item_selected.get_item_precio() # Un item solo se vende a 1/4 parte de su precio original, prefiere completar pedidos!
		var coin_add = floor(precio / 4.0)
		
		if coin_add != 0:
			btn_sold.text = " +" + str(int(coin_add))
			vboxcontainer_sold.visible = true
		else:
			vboxcontainer_sold.visible = false
	
	var text_box = ""
	if last_item_selected is LimitedGenerator:
		text_box = "Toca para obtener recompensas de la caja. "
	
	var text_generator = ""
	if last_item_selected.is_item_generator():
		text_generator = "Toca el generador para obtener un item. "
	
	var text_energy = ""
	# descripciones de energia
	if last_item_selected.tipo == "energy":
		text_energy = "Toca para obtener " + str(int(last_item_selected.precio)) + " de energía. "
	
	var text_cooldown_reduce = ""
	# descripciones de cuando el item es power up cooldown reduce
	if last_item_selected is ItemCooldownReducer:
		text_cooldown_reduce = "Tiene " + format_time(last_item_selected.reduction) + " guardados para reducir."
	
	var text_fusion = ""
	# descripciones según si se puede seguir fusionando
	if last_item_selected.get_item_is_fusion():
		text_fusion = "FUSIONA este item para obtener uno de mayor nivel"
	else:
		text_fusion = "Se ha alcanzado el nivel máximo de fusión"
	label_description.text = text_box + text_generator + text_energy + text_cooldown_reduce + text_fusion

'''Método para trasformar segundos a texto'''
func format_time(seconds: float) -> String:
	var total_seconds := int(ceil(seconds))
	var minutes := total_seconds / 60
	var secs := total_seconds % 60
	return str(minutes).pad_zeros(2) + ":" + str(secs).pad_zeros(2)

'''Método para mostrar el tiempo de generador en caso de que este en enfriamiento'''
func _on_timer_timeout() -> void:
	if last_item_selected == null:
		return

	if last_item_selected.is_item_generator():
		var gen = last_item_selected
		var remaining = gen.get_remaining_cooldown()

		if remaining > 0:
			label_time_item.text = format_time(remaining)
			label_time_item.visible = true
		else:
			label_time_item.text = ""
			label_time_item.visible = false

'''Método para vender'''
func _on_vender_button_down() -> void:
	if last_item_selected == null:
		return
	
	# no se venden items generadores o que estén bloqueados
	if last_item_selected.is_item_generator() or last_item_selected is LimitedGenerator or last_item_selected is ItemModifier or last_item_selected.tipo == "energy":
		return
	
	if last_item_selected.bloqueado != false:
		return
		
	var precio = last_item_selected.get_item_precio() # Un item solo se vende a 1/4 parte de su precio original, prefiere completar pedidos!
	var coin_add = floor(precio / 4.0)
		
	Manageruser.add_coin(coin_add)
	Manageruser.save_global()
	last_slot_selected.empty_slot()
	panel_name_item.visible = false
	label_description.text = "Seleccione un item para obtener más información"
	vboxcontainer_sold.visible = false
	label_time_item.visible = false
	
	emit_signal("item_sold", last_item_selected.get_item_slot_index())
	emit_signal("update_label_coin")
	emit_signal("grid_updated")  # revisar su ya no es necesario colocarlo, puesto que item_sold va a deleteitem


'''Método para abrir el modal que muestra la información del item'''
func _open_modal_info_item():
	if last_item_selected == null:
		return null
		
	if is_open == false:
		emit_signal("open_modal_info", last_item_selected)
	else:
		emit_signal("closed_modal_info")
	
	is_open = !is_open
	
