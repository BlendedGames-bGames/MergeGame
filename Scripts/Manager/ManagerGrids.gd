extends Node
class_name ManagerGrids

var grids := {
	"main": {
		"resource": preload("res://Resouces/GridItems/main-items.tres"),
		"ancho": 16,
		"largo": 4,
		"instance": null
	},
	"inventory": {
		"resource": preload("res://Resouces/GridItems/inventory-items.tres"),
		"ancho": 5,
		"largo": 4,
		"instance": null
	},
}


var save_pending := false

'''Método para obtener la grilla'''
func get_grid(key: String) -> GridItems:
	if not grids.has(key):
		return null
	if grids[key].instance == null:
		# duplicar el recurso la primera vez para crear una instancia independiente
		grids[key].instance = grids[key].resource.duplicate(true)
	return grids[key].instance
	
'''Método para obtener las dimensiones de la grilla'''
func get_dimensions(key: String) -> Dictionary:
	return {
		"ancho": grids[key].ancho,
		"largo": grids[key].largo
	} if key in grids else {}
	
'''Método para guardar datos de las grillas'''
func save_game():
	var save := SaveGame.new()
	
	save.grid_main_data = get_grid("main").serialize()
	save.grid_inventory_data = get_grid("inventory").serialize()
	
	ResourceSaver.save(save, "user://savegame.tres")
	print("Juego guardado")
	
'''Método para cargar datos de las grillas guardados anteriormente'''
func load_game():
	if not FileAccess.file_exists("user://savegame.tres"):
		return
	
	var save = load("user://savegame.tres")
	
	get_grid("main").deserialize(save.grid_main_data)
	get_grid("inventory").deserialize(save.grid_inventory_data)
	
	for item in get_grid("main").gridItems:
		if item is ItemGenerator:
			item.update_state_from_time()

	for item in get_grid("inventory").gridItems:
		if item is ItemGenerator:
			item.update_state_from_time()
	
	print("Juego cargado")
	
'''Método para guardar datos cada 2 segundos'''
func request_save():
	if save_pending:
		return
	save_pending = true
	await get_tree().create_timer(2.0).timeout
	save_game()
	save_pending = false
