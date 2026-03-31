extends Node
class_name TaskManager

'''Representa la estructura de pedidos'''

# Otras variables
var list_task : Array[Dictionary] = [] # lista de pedidos {items : precio}
var MAX_ITEMS : int = 3
var MIN_ITEMS : int = 1

enum TaskType {
	MAIN,
	SPECIAL
}

'''Método para enviar la lista de tareas'''
func get_list_task():
	return list_task

func set_list_task(new_list : Array[Dictionary]):
	list_task = new_list
	
'''Método para crear una tarea
- atributos básicos de una petición, máximo puede tener MAX_ITEMS items
Nota: Ver si hay una mejor forma de elegir los items del pedido que no sea aleatorio
'''
func create_task(tipo) -> Dictionary:
	var all_items = Managergrids.get_item_task(tipo)
	var num_task = randi_range(MIN_ITEMS, MAX_ITEMS) # 1, 2 y 3
	all_items.shuffle()
	var seleccion = all_items.slice(0, num_task)
	var seleccion_ids = []
	
	var precio_temp := 0
	for item in seleccion:
		precio_temp += item.get_item_precio()
		seleccion_ids.append(item.get_item_id())

	return {
		"items": seleccion_ids,
		"precio": precio_temp
	}
	
'''Método para añadir tarea a la lista de tareas'''
func add_task_list(tasks: Dictionary) -> void:
	list_task.append(tasks)
	
	
'''Método para eliminar tarea de la lista de tareas'''
func remove_task_list(task: Dictionary) -> void:
	if list_task.has(task):
		list_task.erase(task)
	
'''Método para convertir los datos a guardar'''
func serialize() -> Array:
	var data := []
	
	for task in list_task:
		data.append({
			"items": task["items"],
			"precio": task["precio"]
		})
	
	return data
	
'''Método para traer los datos para cargar'''
func deserialize(data: Array) -> void:
	list_task.clear()
	
	for task_data in data:
		list_task.append({
			"items": task_data["items"],
			"precio": task_data["precio"]
		})
