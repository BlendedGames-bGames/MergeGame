extends Node
# ManagerConfig

signal world_loaded()

# CONFIGURACIÓN DINÁMICA DE MUNDO, lo que deberia de cambiarse si se quiere otro tipo de items y generadores
var world_config: WorldConfig = null

'''Método para cargar los datos de config'''
func load_world(path: String, world_entry: Dictionary) -> void:
	if path.ends_with(".json"):
		var loader = WorldConfigLoader.new()
		world_config = loader.load_world(path, world_entry)
	else:
		world_config = load(path)
		
	if world_config == null:
		push_error("No se pudo cargar WorldConfig: " + path)
		return
		
	ManagerGrids.reset_grids()
	emit_signal("world_loaded")

func get_items():
	return world_config.item_db

func is_world_empty():
	return world_config == null
	
func get_id_world():
	if is_world_empty():
		return null
	return world_config.id_world
	
