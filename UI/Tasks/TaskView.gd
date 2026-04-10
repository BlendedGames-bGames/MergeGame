extends Control
class_name TaskView

# Señal
signal task_complete(list_item : Array)

# Otras variables
var task_item : Array = [] # itembase
var slots : Array # iconos de los items
var precio : int

# Referencias a nodos
@onready var pedido: PanelContainer = $PanelContainerItems
@onready var button: Button = $PanelContainerItems/Button
@onready var label_precio : Label = $PanelContainer/VBoxContainer/LabelPrecio

func _ready():
	slots = [
		$PanelContainerItems/HBoxContainer/Item1,
		$PanelContainerItems/HBoxContainer/Item2,
		$PanelContainerItems/HBoxContainer/Item3
	]
	
	# conectar botón
	button.pressed.connect(_on_button_down)
			
		
'''Método que reconstruye la información para la tarea'''	
func load_from_data(data: Dictionary):
	task_item = data["items"] # array de ids de itembase
	precio = data["precio"] # precio total del array
	label_precio.text = str(precio) + " +"
	
	await get_tree().process_frame
	
	# limpiar primero
	for slot in slots:
		slot.texture = null

	# luego asignar
	for i in range(min(task_item.size(), slots.size())):
		var base_item = Managergrids.get_item_from_config(task_item[i])
		if base_item != null:
			slots[i].texture = base_item.get_item_icono()
		
	
"""Método que verifica si están los items en Grid"""
func update_state(tipo) -> void:
	var all_items_task = true
	
	var grid_items = Managergrids.get_grid(tipo).array_items  # grid
	
	for i in range(min(task_item.size(), slots.size())):
		var item = Managergrids.get_item_from_config(task_item[i])
		var slot = slots[i]
		
		if item != null and _has_item(item, grid_items):
			_mark_slot(slot, true)
		else:
			_mark_slot(slot, false)
			all_items_task = false
			
	_mark_task(all_items_task)
	
	
	
'''Método que compara si los items de la tarea están en la grilla'''
func _has_item(task_item: ItemBase, items: Array) -> bool:
	for item in items:
		if item == null:
			continue
			
		if item.get_item_bloqueado():
			continue
			
		if item is ItemGenerator or item is ItemModifier:
			continue
			
		if item.get_item_id() == task_item.get_item_id():
			return true
			
	return false

'''Método simple para marcar en caso de que esten todos los items'''
func _mark_task(all_items : bool) -> void:
	if all_items:
		pedido.modulate = Color(1, 0.6, 0.6) # rojo
		button.visible = true
	else:
		pedido.modulate = Color(1,1,1) # normal
		button.visible = false

'''Método simple para marcar los items que están en el hboxcontainer'''
func _mark_slot(slot: TextureRect, state: bool) -> void:
	if state:
		slot.modulate = Color(0.6, 1, 0.6) # verde suave
	else:
		slot.modulate = Color(1, 1, 1)
		
		
func _on_button_down() -> void:
	await Manageruser.add_coin(precio)
	await emit_signal("task_complete", task_item)
	self.queue_free()	# libero la tarea


	
