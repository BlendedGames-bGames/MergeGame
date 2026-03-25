extends Resource
class_name TaskBase

# Otras variables
var list_task : Array = []
var MAX_ITEMS : int = 3
var MIN_ITEMS : int = 1
var precio : int


enum TaskType {
	MAIN,
	SPECIAL
}

'''Método para enviar la lista de tareas'''
func get_list_task():
	return list_task

'''Método para obtener todos los generadores de la grilla'''
func _get_generators(grid: Array) -> Array:
	var gens : Array = []
	for item in grid:
		if item is ItemGenerator and not gens.has(item):
			gens.append(item)
	return gens
	
'''Método para crear una tarea
- atributos básicos de una petición, máximo puede tener MAX_ITEMS items
'''
func create_task(tipo) -> Array:
	var grid = Managergrids.get_grid(tipo).get_griditems()
	var precio_temp = 0
	var generators = _get_generators(grid)
	var num_task = randi_range(MIN_ITEMS, MAX_ITEMS) # 1, 2 o 3
	
	# juntar todos los ítems de todos los generadores
	var all_items : Array = []
	for gen in generators:
		for item in gen.items.keys():
			if not all_items.has(item):
				all_items.append(item)
				
	# mezclar y tomar los primeros num_task
	all_items.shuffle()
	var seleccion = all_items.slice(0, num_task)
	
	for item in seleccion:
		precio_temp += item.precio
	
	precio = precio_temp
	
	'''
	for task in seleccion:
		print("add_task: seleccionados: ", task.nombre)
	'''
	return seleccion
	
'''Método para añadir tarea a la lista de tareas'''
func add_task_list(tasks: Array) -> void:
	list_task.append(tasks)
	
'''Método para eliminar tarea de la lista de tareas'''
func remove_task_list(task: Array) -> void:
	if list_task.has(task):
		list_task.erase(task)
	
