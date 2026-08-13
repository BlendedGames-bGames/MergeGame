extends Node
# Autoload es ManagerStack

signal update_icon_stack()

var stack_items : Array = [] # id de items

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

func save_stack_only() -> bool:
	if ManagerBenchmark.should_skip_game_save():
		return false

	var id_world := ManagerConfig.get_id_world()
	if id_world == null or id_world == -1:
		push_error("No hay id_world válido para guardar stack")
		return false

	var save := ManagerGrids._load_or_create_save(id_world)

	# Solo se reemplaza esta sección.
	save.stack_data = ManagerStack.serialize()

	var filename := ManagerGrids._get_save_filename(id_world)

	var config = ConfigFile.new()
	# Guardamos únicamente la parte del stack
	config.set_value("save", "stack_data", save.stack_data)

	var err := config.save_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err != OK:
		push_error("Error al guardar stack: %s" % str(err))
		return false

	return true
