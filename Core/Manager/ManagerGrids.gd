extends Node

enum GridType {
	MAIN,
	INVENTORY
}

var save_pending := false

# Definición de grids
var grids := {
	GridType.MAIN: {"instance": null},
	GridType.INVENTORY: {"instance": null},
}

'''Método para inicializar todos los valores de la grilla a nulos'''
func reset_grids():
	for tipo in grids.keys():
		grids[tipo].instance = null

'''Método para obtener la grilla'''
func get_grid(tipo: int) -> GridItems:
	if not grids.has(tipo):
		push_error("GridType inválido")
		return null
	if grids[tipo].instance == null:
		var dims = get_dimensions(tipo)
		var area = dims["ancho"] * dims["largo"]
		var grid = GridItems.new()
		grid.create_items_array(area)
		grids[tipo].instance = grid
		
	return grids[tipo].instance
	
'''Método para obtener las dimensiones de la grilla'''
func get_dimensions(tipo: int) -> Dictionary:
	if ManagerConfig.is_world_empty():
		print("mundo vacio")
		return {}
		
	match tipo:
		GridType.MAIN:
			return {"ancho": ManagerConfig.world_config.grid_main_ancho, "largo": ManagerConfig.world_config.grid_main_largo}
		GridType.INVENTORY:
			return {"ancho": ManagerConfig.world_config.grid_inventory_ancho, "largo": ManagerConfig.world_config.grid_inventory_largo}
	return {}
	
'''Método para obtener los items de la grilla que si se puedan usar para tareas'''
func get_item_order(tipo) -> Array[ItemBase]:
	print("ENTRO")
	var grid = get_grid(tipo)
	if not grid:
		return []
	
	var items : Array[ItemBase] = []
	var ids_procesados : Dictionary = {} # Filtro de unicidad
	
	# Obtener generadores válidos
	var gens : Array[ItemGenerator] = []
	for item in grid.array_items:
		if item is ItemGenerator and not (item is ItemModifier or item is LimitedGenerator):
			if not item.get_item_bloqueado() and not item in gens:
				gens.append(item)
	# Recolectar todas las categorías de los generadores
	var categorias : Array[String] = []
	for g in gens:
		for cat in g.category_chain:
			if not categorias.has(cat):
				categorias.append(cat)
				
	# Buscar ítems en el catálogo global (item_db es Array[ItemBase])
	for base_item in ManagerConfig.world_config.item_db:
		if base_item == null:
			continue
		
		# Validaciones de tipo (evitamos generadores, modificadores, etc.)
		if not (base_item is ItemGenerator or base_item is ItemModifier or base_item is LimitedGenerator):
			# Si el ítem pertenece a alguna categoría de la cadena
			if categorias.has(base_item.tipo):
				if not ids_procesados.has(base_item.item_id):
					items.append(base_item)
					ids_procesados[base_item.item_id] = true
	return items
	
	
'''Método para traer todos los items según un tipo'''
func get_items_by_type(base_item : ItemBase):
	var tipo = base_item.get_item_tipo()
	var grid = ManagerConfig.world_config.item_db
	if not grid: return false
	
	var array_items = []
	for item in grid:
		if item and item.get_item_tipo() == tipo:
			array_items.append(item)
			
	return array_items
	
'''Método para ver si se puede eliminar un item'''
func get_index_by_item(tipo: GridType, item_id: String):
	var grid = get_grid(tipo)
	if not grid: return false

	# Buscamos el ítem
	var item =  grid. get_item_by_id(item_id)
	if item != null:
		return item.slot_index
	
'''Método para revisar si se cumple una orden'''
func has_required_items(required_ids: Array[String]) -> bool:
	var grid = get_grid(GridType.MAIN)
	if not grid: return false

	# Creamos un Set (o array rápido) de lo que hay en el tablero
	var ids_en_tablero = []
	for item in grid.array_items:
		if item and not item.get_item_bloqueado():
			ids_en_tablero.append(item.get_item_id())

	# Verificamos si CADA requisito está en esa lista
	for id_necesitado in required_ids:
		if not ids_en_tablero.has(id_necesitado):
			return false # En cuanto falte uno, la orden no se puede entregar
			
	return true
	
'''Método para poblar datos desde config'''
func populate_grid_from_config(tipo: int) -> void:
	if ManagerConfig.is_world_empty():
		push_error("WorldConfig no asignado")
		return
		
	var grid = get_grid(tipo)
	
	# Asegurar tamaño del array según dimensiones del mundo
	var dims = get_dimensions(tipo)
	if dims.is_empty():
		push_error("Dimensiones no definidas para tipo de grilla: %s" % str(tipo))
		return
		
	var area = dims["ancho"] * dims["largo"]
	
	if grid.array_items.size() == 0:
		grid.create_items_array(area)
		
	# No sobreescribir si ya hay datos 
	if not grid._is_grid_empty():
		return
		
	# Seleccionar layout según tipo
	var layout: Array[GridSlotConfig] = []
	match tipo:
		GridType.MAIN:
			layout = ManagerConfig.world_config.grid_main_layout.grid_config
		GridType.INVENTORY:
			layout = ManagerConfig.world_config.grid_inventory_layout.grid_config
			
	print("POBLAR MUNDO: ", ManagerConfig.world_config.name_world)
	# Poblar slots con items del layout
	for slot_config in layout:
		var slot: int = slot_config.slot
		var id: String = slot_config.id
		var bloqueado: bool = slot_config.bloqueado
		var bloqueado_completo: bool = slot_config.bloqueado_completo
		
		var item_res: ItemBase = get_item_from_config(id)
		if item_res == null:
			push_error("Item no encontrado en config: " + id)
			continue
		var new_item: ItemBase = item_res.duplicate(true)
		new_item.slot_index = slot
		new_item.bloqueado = bloqueado
		new_item.bloqueado_completo = bloqueado_completo
		# inicializar generadores
		if new_item is ItemGenerator or new_item is LimitedGenerator:
			new_item.initialize_runtime()
			
		grid.add_item(new_item, slot)
		#print("Agregado item ", new_item.nombre, " en slot ", slot, " con bloqueo parcial: ", new_item.bloqueado, " y con bloqueo completo: ", new_item.bloqueado_completo)


'''Método para obtener los items de config'''
func get_item_from_config(id: String) -> ItemBase:
	var array_item = ManagerConfig.get_items()
	for item in array_item:
		if item.item_id == id:
			return item
	return null
	
'''Método para salvar progreso de la grilla'''
func save_game():
	var id_world = ManagerConfig.get_id_world()
	if id_world == null or id_world == -1:
		push_error("No hay id_world válido para guardar juego")
		return
	
	var main_grid = get_grid(GridType.MAIN)
	var inv_grid = get_grid(GridType.INVENTORY)
	if main_grid == null or inv_grid == null:
		push_error("No hay grillas válidas para guardar")
		return
	if main_grid.array_items.is_empty() and inv_grid.array_items.is_empty():
		push_warning("Intento de guardar con grillas vacías, cancelado")
		return
	
	var save := SaveGame.new()
	var main_serialized = main_grid.serialize()
	var inv_serialized = inv_grid.serialize()

	# defino a un bug que creo que es por eso, valido antes de guardar
	if not main_serialized.is_empty():
		save.grid_main_data = main_serialized
	else:
		save.grid_main_data = save.grid_main_data # mantener lo que ya tenía

	if not inv_serialized.is_empty():
		save.grid_inventory_data = inv_serialized
	else:
		save.grid_inventory_data = save.grid_inventory_data

	save.stack_data = ManagerStack.serialize()
	save.orders_data = Managerorder.serialize()
	
	var filename = "user://savegame_world_%s.tres" % str(id_world)
	var err = ResourceSaver.save(save, filename)
	if err == OK:
		print("Juego guardado:", filename)
	else:
		push_error("Error al guardar juego: %s" % str(err))



'''Método para cargar progreso de la grilla'''
func load_game():
	Managerorder.reset()
	if ManagerConfig.is_world_empty():
		push_error("No hay world_config asignado")
		return
	#print("id config: ", ManagerConfig.get_id_world())
	var filename = "user://savegame_world_%s.tres" % str(ManagerConfig.get_id_world())
	if not FileAccess.file_exists(filename):
		print("NO HAY SAVE para este mundo:", filename)
		return
	var save = load(filename)
	get_grid(GridType.MAIN).deserialize(save.grid_main_data, ManagerConfig.world_config)
	get_grid(GridType.INVENTORY).deserialize(save.grid_inventory_data, ManagerConfig.world_config)
	ManagerStack.deserialize(save.stack_data)
	Managerorder.deserialize(save.orders_data)
		
	# Actualizar generadores
	for tipo in grids.keys():
		for item in get_grid(tipo).array_items:
			if item is ItemGenerator:
				item.update_state_from_time()
	print("Juego cargado del mundo: world_%s" % ManagerConfig.get_id_world())

func request_save():
	if save_pending:
		return
	save_pending = true
	await get_tree().create_timer(2.0).timeout
	await save_game()
	save_pending = false
