extends Node
class_name ManagerStack

var stack_items : Array = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


'''Método que verifica si hay algún elemento en el stack'''
func is_stack_empty():
	return stack_items.size() == 0

'''Método para devolver el item más antiguo de la pila'''
func get_top_stack() -> String:
	if is_stack_empty():
		return ""
		
	else:
		return stack_items[0] # devuelve un String
		
'''Método para agregar el id del item al stack'''
func add_item_stack(item_id : String) -> void:
	stack_items.append(item_id)

'''Método para remover el top del stack'''	
func remove_top_stack() -> void:
	if not is_stack_empty():
		stack_items.remove_at(0)
	
func serialize() -> Array:
	return stack_items.duplicate()

func deserialize(data: Array) -> void:
	stack_items = data.duplicate()
