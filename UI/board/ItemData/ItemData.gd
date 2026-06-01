extends Control
class_name ItemData

# Señales
signal grid_updated
signal update_label_coin()
signal item_sold(slot_index : int)

# Otras variables
var last_item_selected : ItemBase
var last_slot_selected : Slot

# Referencias de nodos
@onready var label_item_name : Label = %LabelItemNameItemData
@onready var label_description : Label = %LabelDescriptionItemData
@onready var btn_sold : Button = %ButtonSoldItemData
@onready var label_time_item : Label = %LabelTimeGeneratorItemData
@onready var timer : Timer = $Timer

func _ready():
	timer.timeout.connect(_on_timer_timeout)
	
'''Método para mostrar información del item'''
func show_item(item: ItemBase, slot: Slot) -> void:
	if item == null:
		return
		btn_sold.visible = false
	
	last_item_selected = item
	last_slot_selected = slot
	label_item_name.text = item.nombre + " (LV" + str(item.nivel) + ")"
	label_time_item.text = ""
	
	# habilitar botón de vender
	if last_item_selected.is_item_generator() or last_item_selected is LimitedGenerator or last_item_selected is ItemModifier or last_item_selected.bloqueado != false or last_item_selected.bloqueado_completo != false:
		btn_sold.visible = false
	else:
		btn_sold.visible = true
	
	
	# descripciones según si se puede seguir fusionando
	if last_item_selected.get_item_is_fusion():
		label_description.text = "FUSIONA este item para\nobtener uno de mayor nivel"
	else:
		label_description.text = "Se ha alcanzado el nivel máximo\nde fusión"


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
	if last_item_selected.is_item_generator() or last_item_selected is LimitedGenerator or last_item_selected is ItemModifier:
		return
	
	if last_item_selected.bloqueado != false:
		return
		
	Manageruser.add_coin(last_item_selected.get_item_precio())
	Manageruser.save_global()
	last_slot_selected.empty_slot()
	
	emit_signal("item_sold", last_item_selected.get_item_slot_index())
	emit_signal("update_label_coin")
	emit_signal("grid_updated")  # revisar su ya no es necesario colocarlo, puesto que item_sold va a deleteitem
