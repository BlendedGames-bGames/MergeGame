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

func get_id_world() -> int:
	if is_world_empty():
		return -1
	return world_config.id_world


'''Método para seleccionar un mundo que ya fue descargado y procesado'''
func select_loaded_world(id_world: int) -> bool:
	
	for entry in global.list_worlds:
		print("LISTA DE MUNDOS:\n", entry)
		if not entry is Dictionary:
			continue

		var candidate = entry["world_config"]

		if candidate == null:
			continue

		if not candidate is WorldConfig:
			continue

		if candidate.id_world == id_world:
			world_config = candidate

			print(
				"ManagerConfig: mundo seleccionado: ",
				id_world
			)
			
			global.current_world_dir = entry["dir"]
			global.current_characters_dir = entry["characters"]
			global.current_backgrounds_dir = entry["background"]
			global.current_items_dir = entry["items"]
			global.current_other_dir = entry["other"]

			return true

	push_error(
		"No se encontró WorldConfig para el mundo %s"
		% id_world
	)

	return false
