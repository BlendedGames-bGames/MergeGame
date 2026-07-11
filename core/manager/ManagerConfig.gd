extends Node
# ManagerConfig

signal world_loaded()

var world_config: WorldConfig = null

var cached_backgrounds : Dictionary = {}

func load_world(data: Dictionary, world_entry: Dictionary) -> WorldConfig:
	var loader = WorldConfigLoader.new()
	
	await ManagerApi.api_content_game.preload_world_assets(data, world_entry)
	print("Se descargaron: ", ManagerApi.api_content_game.num_resources, " img")
	world_config = await loader.load_world_with_json(data, world_entry)

	if world_config == null:
		push_error("No se pudo cargar WorldConfig desde JSON")
		return null

	ManagerGrids.reset_grids()
	emit_signal("world_loaded")
	return world_config

func get_items():
	return world_config.item_db

func is_world_empty():
	return world_config == null

func get_id_world():
	if is_world_empty():
		return null
	return world_config.id_world
