extends Control
class_name Task

# Señal
signal task_complete(list_item : Array)

# Otras variables
var task_content : Array = []
var slots : Array

# Referencias a nodos
@onready var pedido: Control = $Pedido
@onready var button: Button = $Pedido/Button
@onready var label_precio : Label = $PanelContainer/VBoxContainer/LabelPrecio

func _ready():
	slots = [
		$Pedido/PanelContainerItems/HBoxContainer/Item1,
		$Pedido/PanelContainerItems/HBoxContainer/Item2,
		$Pedido/PanelContainerItems/HBoxContainer/Item3
	]
	
	# conectar botón
	button.pressed.connect(_on_button_down)
			
'''Método para colocar los iconos de los items a los de task'''
func init_icon_task(task: Array) -> void:
	task_content = task
	# asignando texturas de los items
	for i in range(min(task.size(), slots.size())):
		slots[i].texture = task[i].icono
		
'''Método que devuelve los items que no están bloqueados'''
func get_unlocked_items(grid_array: Array) -> Array:
	var unlocked_items: Array = []
	for item in grid_array:
		if item is ItemBase and item.bloqueado == false:
			unlocked_items.append(item)
	return unlocked_items
	
'''Método que verifica si está los items en Grid'''
func update_state(grid_array: Array) -> void:
	var all_items_task = true
	var unlocked_items = get_unlocked_items(grid_array)
	
	for i in range(task_content.size()):
		var task_item = task_content[i]
		var slot = slots[i]
		
		if _has_item(task_item, unlocked_items):
			_mark_slot(slot, true)
		else:
			_mark_slot(slot, false)
			all_items_task = false
	
	# la tarea tiene todos sus items
	_mark_task(all_items_task)
	
'''Método que compara si los items de la tarea están en la grilla'''
func _has_item(task_item: ItemBase, items: Array) -> bool:
	for item in items:
		if item.item_id == task_item.item_id:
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
	var num = int(label_precio.text)
	print("presionado! el precio es: ", num)
	await Manageruser.add_coin(num)
	await emit_signal("task_complete", self.task_content)
	self.queue_free()	# libero la tarea
