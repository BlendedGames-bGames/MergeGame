extends Node

enum GridType {
	MAIN,
	INVENTORY
}


var save_timer: Timer
var is_loading_game: bool = false

# Definición de grids
var grids := {
	GridType.MAIN: {"instance": null},
	GridType.INVENTORY: {"instance": null},
}

func _ready() -> void:
	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 1.0
	save_timer.timeout.connect(_on_save_timer_timeout)
	add_child(save_timer)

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
	var grid = get_grid(tipo)
	if not grid:
		return []
	
	var items : Array[ItemBase] = []
	var ids_procesados : Dictionary = {} # Filtro de unicidad
	
	# Obtener generadores válidos
	var gens : Array = []
	for item in grid.array_items:
		if item is ItemGenerator or item is LimitedGenerator:
			if not item.get_item_bloqueado() and not item in gens:
				var gens_temp = _get_generator_item(item)
				gens = gens + gens_temp
			
	var resultado : Array = []
	for g in gens:
		if not g in resultado:
			resultado.append(g)
	gens = resultado
	
	#for g in gens:
	#	print("resultado gens: ", g.nombre)
	
	# Recolectar todas las categorías de los generadores
	var categorias : Array[String] = _get_category(gens)
		
	categorias = _agregate_category(categorias.duplicate())
	
	#for c in categorias:
	#	print("resultado categoria: ", c)
				
	# Buscar ítems en el catálogo global (item_db es Array[ItemBase])
	for base_item in ManagerConfig.world_config.item_db:
		if base_item == null:
			continue
		
		# Validaciones de tipo (evitamos generadores, modificadores, etc.)
		if not base_item is ItemModifier and not base_item is ItemGenerator and not base_item is LimitedGenerator:
			# Si el ítem pertenece a alguna categoría de la cadena
			if categorias.has(base_item.tipo):
				if not ids_procesados.has(base_item.item_id):
					items.append(base_item)
					ids_procesados[base_item.item_id] = true
					#print("item posible: ", base_item.nombre)
	return items
	
	
'''Método para obtener las categorías de un generador'''
func _get_category(gens : Array) -> Array[String]:
	var categorias : Array[String] = []
	for g in gens:
		for cat in g.category_chain:
			if not categorias.has(cat):
				categorias.append(cat)
	return categorias
	
'''Método para obtener nuevas categorias'''
func _agregate_category(category : Array[String]) -> Array[String]:
	for c in category:
		var array_items = ManagerConfig.world_config.get_items_category(c)
		for it in array_items:
			if it is LimitedGenerator and not it.category_chain.is_empty():
				for cat in it.category_chain:
					if not category.has(cat):
						category.append(cat)
	return category
	
'''Método para obtener todos los generadores de un item de manera recursiva'''
func _get_generator_item(item : ItemBase) -> Array:
	var array_gens : Array = []
	if item is ItemGenerator:
		array_gens.append(item)
	return array_gens
	
"""Método para traer todos los items según un tipo, ordenados y sin duplicados"""
func get_items_by_type(base_item : ItemBase):
	var tipo = base_item.get_item_tipo()
	var grid = ManagerConfig.world_config.item_db
	if not grid: 
		return []
	
	var array_items = []
	var seen_ids = {}
	
	for item in grid:
		if item and item.get_item_tipo() == tipo:
			if not seen_ids.has(item.get_item_id()):
				seen_ids[item.get_item_id()] = true
				array_items.append(item)
	# Ordenar por nivel
	array_items.sort_custom(func(a, b):
		return a.get_item_nivel() < b.get_item_nivel()
	)
	return array_items

	
'''Método para ver si se puede eliminar un item'''
func get_index_by_item(tipo: GridType, item_id: String):
	var grid = get_grid(tipo)
	if not grid: return -1

	# Buscamos el ítem
	var item =  grid. get_item_by_id(item_id)
	if item != null:
		return item.slot_index
		
	return -1
	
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

'''Método para reiniciar grilla'''
func reset_grids_from_config() -> bool:
	cancel_pending_save()

	if ManagerConfig.is_world_empty():
		push_error(
			"No existe WorldConfig seleccionado"
		)
		return false

	for grid_type in [
		GridType.MAIN,
		GridType.INVENTORY
	]:
		var grid_items: GridItems = get_grid(grid_type)

		if grid_items == null:
			return false

		var dimensions = get_dimensions(grid_type)
		var area := int(dimensions.ancho * dimensions.largo)
		grid_items.create_items_array(area)
		populate_grid_from_config(grid_type)

	return true

func cancel_pending_save() -> void:
	if save_timer != null and not save_timer.is_stopped():
		save_timer.stop()

'''Método para obtener los items de config'''
func get_item_from_config(id: String) -> ItemBase:
	var array_item = ManagerConfig.get_items()
	for item_template: ItemBase in array_item:
		if item_template.item_id == id:
			var new_item := item_template.duplicate(true) as ItemBase
			return new_item
	return null
	
'''Método que recupera un save'''
func _get_save_filename(id_world: int) -> String:
	return "user://savegame_world_%s.cfg" % str(id_world)


'''Método que identifica si se tiene que cargar o guardar'''
func _load_or_create_save(id_world: int) -> SaveGame:
	var filename := _get_save_filename(id_world)

	if FileAccess.file_exists(filename):
		var existing_save := SaveGame.new()
		existing_save.world_id = id_world
		return existing_save

	# no existe archivo
	var new_save := SaveGame.new()
	new_save.world_id = id_world
	return new_save

	
'''Método para salvar progreso de la grilla'''
func save_game() -> bool:
	if ManagerBenchmark.should_skip_game_save():
		return false

	var id_world : int = ManagerConfig.get_id_world()
	if id_world == -1:
		push_error("No hay id_world válido para guardar juego")
		return false

	var main_grid = get_grid(GridType.MAIN)
	var inv_grid = get_grid(GridType.INVENTORY)

	if main_grid == null or inv_grid == null:
		push_error("No hay grillas válidas para guardar")
		return false

	var main_serialized: Array = main_grid.serialize()
	var inv_serialized: Array = inv_grid.serialize()

	var save := _load_or_create_save(id_world)
	save.world_id = id_world
	save.grid_main_data = main_serialized
	save.grid_inventory_data = inv_serialized
	save.stack_data = ManagerStack.serialize()
	save.orders_data = Managerorder.serialize()

	var filename := _get_save_filename(id_world)

	var config = ConfigFile.new()
	config.set_value("save", "world_id", save.world_id)
	config.set_value("save", "grid_main_data", save.grid_main_data)
	config.set_value("save", "grid_inventory_data", save.grid_inventory_data)
	config.set_value("save", "stack_data", save.stack_data)
	config.set_value("save", "orders_data", save.orders_data)

	var err := config.save_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err != OK:
		push_error("Error al guardar juego: %s" % str(err))
		return false

	#print("Juego guardado: ", filename)
	return true

'''Método para traer los datos'''
func load_game() -> void:
	cancel_pending_save()
	is_loading_game = true
	Managerorder.reset()

	if ManagerConfig.is_world_empty():
		push_error("No hay world_config asignado")
		is_loading_game = false
		return

	var id_world := ManagerConfig.get_id_world()
	var filename := _get_save_filename(id_world)

	var config = ConfigFile.new()
	var err = config.load_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err != OK:
		print("NO HAY SAVE para este mundo: ", filename)
		is_loading_game = false
		return

	var save = SaveGame.new()
	save.world_id = config.get_value("save", "world_id", -1)
	save.grid_main_data = config.get_value("save", "grid_main_data", [])
	save.grid_inventory_data = config.get_value("save", "grid_inventory_data", [])
	save.stack_data = config.get_value("save", "stack_data", [])
	save.orders_data = config.get_value("save", "orders_data", [])

	get_grid(GridType.MAIN).deserialize(save.grid_main_data, ManagerConfig.world_config)
	get_grid(GridType.INVENTORY).deserialize(save.grid_inventory_data, ManagerConfig.world_config)

	ManagerStack.deserialize(save.stack_data)
	Managerorder.deserialize(save.orders_data)

	for grid_type in grids.keys():
		for item in get_grid(grid_type).array_items:
			if item is ItemGenerator:
				item.update_state_from_time()

	is_loading_game = false
	#print("Juego cargado del mundo: world_%s" % id_world)


func request_save() -> void:
	if ManagerBenchmark.should_skip_game_save():
		return
	if is_loading_game:
		return
	save_timer.start()


func _on_save_timer_timeout() -> void:
	if is_loading_game:
		return

	save_game()

'''Cancela el guardado pendiente y guarda inmediatamente'''
func flush_save() -> bool:
	if save_timer != null and not save_timer.is_stopped():
		save_timer.stop()

	return save_game()
