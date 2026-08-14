extends Node
# Autoload es ManagerStack

signal update_icon_stack()

var stack_items : Array = []


func is_stack_empty():
	return stack_items.size() == 0


func get_top_stack() -> String:
	if is_stack_empty():
		return ""
	else:
		return stack_items[0]


func add_item_stack(item_id : String) -> void:
	stack_items.append(item_id)


func remove_top_stack() -> void:
	if not is_stack_empty():
		stack_items.remove_at(0)


func serialize() -> Array:
	return stack_items.duplicate()


func deserialize(data: Array) -> void:
	stack_items = data.duplicate()


func load_stack_only() -> void:
	var id_world := ManagerConfig.get_id_world()

	if id_world == null or id_world == -1:
		stack_items.clear()
		return

	var filename := ManagerGrids._get_save_filename(id_world)

	if not FileAccess.file_exists(filename):
		stack_items.clear()
		print("Stack vacío para world_", id_world)
		return

	var config := ConfigFile.new()

	var err := config.load_encrypted_pass(
		filename,
		global.ENCRYPTION_KEY
	)

	if err != OK:
		stack_items.clear()
		push_error("No se pudo cargar el stack del mundo")
		return

	var data : Array = config.get_value(
		"save",
		"stack_data",
		[]
	)

	deserialize(data)

	print(
		"Stack cargado de world_",
		id_world,
		": ",
		stack_items
	)


func save_stack_only() -> bool:
	var id_world := ManagerConfig.get_id_world()

	if id_world == null or id_world == -1:
		push_error("No hay id_world válido para guardar stack")
		return false

	var filename := ManagerGrids._get_save_filename(id_world)
	var config := ConfigFile.new()

	if FileAccess.file_exists(filename):
		var err_load := config.load_encrypted_pass(
			filename,
			global.ENCRYPTION_KEY
		)

		if err_load != OK:
			push_error("No se pudo cargar el save para guardar stack")
			return false
	else:
		config.set_value("save", "world_id", id_world)

	config.set_value(
		"save",
		"stack_data",
		serialize()
	)

	var err := config.save_encrypted_pass(
		filename,
		global.ENCRYPTION_KEY
	)

	if err != OK:
		push_error("Error al guardar stack: %s" % str(err))
		return false

	print(
		"Stack guardado para world_",
		id_world,
		": ",
		stack_items
	)

	return true
