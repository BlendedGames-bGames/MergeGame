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
@onready var item_data_label : Label = $PanelContainer/LabelItem
@onready var descripcion_label : Label = $PanelContainerItem/MarginContainer/VBoxContainer/LabelDescripcion
@onready var button_vender : Button = $PanelContainerItem/MarginContainer/VBoxContainer/Venders


'''Método para mostrar información del item'''
func show_item(item: ItemBase, slot: Slot) -> void:
	if item == null:
		return
	
	last_item_selected = item
	last_slot_selected = slot
	item_data_label.text = item.nombre + " (LV" + str(item.nivel) + ")"
	
	# descripciones según si se puede seguir fusionando
	if last_item_selected.get_item_is_fusion():
		descripcion_label.text = "FUSIONA este item para obtener uno de mayor nivel"
	else:
		descripcion_label.text = "Se ha alcanzado el nivel máximo de fusión"


'''Método para trasformar segundos a texto'''
func format_time(seconds: float) -> String:
	var total_seconds := int(ceil(seconds))
	var minutes := total_seconds / 60
	var secs := total_seconds % 60
	
	return str(minutes).pad_zeros(2) + ":" + str(secs).pad_zeros(2)


'''Método para vender'''
func _on_vender_button_down() -> void:
	if last_item_selected == null:
		return
	
	if last_item_selected is ItemGenerator:
		return
	
	if last_item_selected.bloqueado != false:
		return
	
	Manageruser.add_coin(last_item_selected.get_item_precio())
	last_slot_selected.empty_slot()
	
	emit_signal("item_sold", last_item_selected.get_item_slot_index())
	emit_signal("update_label_coin")
	emit_signal("grid_updated")
