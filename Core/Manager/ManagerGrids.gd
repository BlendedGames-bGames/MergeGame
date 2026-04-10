extends Node
class_name ManagerGrids

enum GridType {
	MAIN,
	INVENTORY
}

# CONFIGURACIÓN DINÁMICA DE MUNDO, lo que deberia de cambiarse si se quiere otro tipo de items y generadores
var world_config: WorldConfig = null

# Definición de grids
var grids := {
	GridType.MAIN: {
		"resource": preload("res://Grid/Data/Resources/main-items.tres"),
		"ancho": 16,
		"largo": 4,
		"instance": null
	},
	GridType.INVENTORY: {
		"resource": preload("res://Grid/Data/Resources/inventory-items.tres"),
		"ancho": 5,
		"largo": 4,
		"instance": null
	},
}

var save_pending := false

'''Método para cargar los datos de config'''
func load_world(path: String) -> void:
	world_config = load(path)
	
	if world_config == null:
		push_error("No se pudo cargar WorldConfig: " + path)
		return
	
	print("World cargado:", path)
	reset_grids()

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
		grids[tipo].instance = grids[tipo].resource.duplicate(true)
		
	return grids[tipo].instance

'''Método para obtener las dimensiones de la grilla'''
func get_dimensions(tipo: int) -> Dictionary:
	if not grids.has(tipo):
		return {}
		
	return {
		"ancho": grids[tipo].ancho,
		"largo": grids[tipo].largo
	}
	
'''Método para obtener los items de la grilla que si se puedan usar para tareas'''
func get_item_task(tipo) -> Array:
	var grid = get_grid(tipo)
	var gens = []
	var items = []
	
	# obtener generadores
	for item in grid.array_items:
		if item is ItemGenerator and not item is ItemModifier and not gens.has(item) and item.get_item_bloqueado() == false:
			gens.append(item)
			
	# obtener items de generadores
	for g in gens:
		for id in g.items.keys():
			var base_item = get_item_from_config(id)
			
			if base_item != null and not items.has(base_item) and not base_item is ItemGenerator and not base_item is ItemModifier:
				items.append(base_item)
			
	return items
	
'''Método para poblar datos desde config'''
func populate_grid_from_config(tipo: int) -> void:
	if world_config == null:
		push_error("WorldConfig no asignado")
		return
		
	var grid = get_grid(tipo)
	
	# Asegurar tamaño del array
	var dims = get_dimensions(tipo)
	var area = dims.ancho * dims.largo
	
	if grid.array_items.size() == 0:
		grid.create_items_array(area)
	
	# No sobreescribir si ya hay datos (save cargado)
	if not grid._is_grid_empty():
		return
	
	var layout = []
	
	match tipo:
		GridType.MAIN:
			layout = world_config.grid_main_layout
			
		GridType.INVENTORY:
			if "grid_inventory_layout" in world_config:
				layout = world_config.grid_inventory_layout
	
	for data in layout:
		if not data.has("slot") or not data.has("item"):
			continue
			
		var slot = data["slot"]
		var id = data["item"]
		var bloqueado = data["bloqueado"]
		
		var item_res = get_item_from_config(id)
		if item_res == null:
			push_error("Item no encontrado en config: " + id)
			continue
		
		var new_item = item_res.duplicate(true)
		new_item.slot_index = slot
		new_item.bloqueado = bloqueado
		
		# inicializar generadores
		if new_item is ItemGenerator:
			new_item.initialize_runtime()
		
		grid.add_item(new_item, slot)
		print("Agregado item ", new_item.nombre, " en slot ", slot)

'''Método para obtener los items de config'''
func get_item_from_config(id: String) -> ItemBase:
	if world_config.item_db.has(id):
		return world_config.item_db[id]
		
	return null

'''Método para salvar progreso de la grilla'''
func save_game():
	var save := SaveGame.new()
	
	save.grid_main_data = get_grid(GridType.MAIN).serialize()
	save.grid_inventory_data = get_grid(GridType.INVENTORY).serialize()
	
	save.task_data = Taskmanager.serialize()
	save.stack_data = Managerstack.serialize()
	
	save.user_level = Manageruser.get_level()
	save.user_energy = Manageruser.get_energy()
	save.user_coin = Manageruser.get_coin()
	save.user_exp = Manageruser.get_exp()
	save.user_next_energy_time = Manageruser.next_energy_time
	
	ResourceSaver.save(save, "user://savegame.tres")
	print("Juego guardado")

'''Método para cargar progreso de la grilla'''
func load_game():
	if not FileAccess.file_exists("user://savegame.tres"):
		print("NO HAY SAVE")
		return
	
	var save = load("user://savegame.tres")
	
	get_grid(GridType.MAIN).deserialize(save.grid_main_data, world_config)
	get_grid(GridType.INVENTORY).deserialize(save.grid_inventory_data, world_config)
	Taskmanager.deserialize(save.task_data)
	Managerstack.deserialize(save.stack_data)
	
	# usuario
	Manageruser.set_level(save.user_level)
	Manageruser.set_energy(save.user_energy)
	Manageruser.set_coin(save.user_coin)
	Manageruser.set_exp(save.user_exp)
	Manageruser.set_next_energy_time(save.user_next_energy_time)

	Manageruser._update_energy()  # esto está bien
	
	# Actualizar generadores
	for tipo in grids.keys():
		for item in get_grid(tipo).array_items:
			if item is ItemGenerator:
				item.update_state_from_time()
	
	print("Juego cargado")


func request_save():
	if save_pending:
		return
		
	save_pending = true
	await get_tree().create_timer(2.0).timeout
	
	save_game()
	save_pending = false
