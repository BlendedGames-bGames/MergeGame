extends Control
class_name Loading

@onready var progress_bar: ProgressBar = $VBoxContainer/ProgressBar
@onready var status_label: Label = $VBoxContainer/StatusLabel

var baseUrlContent = "https://aracelyu.github.io/game-world-data/"

func _ready() -> void:
	progress_bar.value = 0
	status_label.text = "Cargando mundos..."
	await _load_worlds()
	print("TERMINO DE CARGAR MUNDOS")
	get_tree().change_scene_to_file("res://ui/main/Main.tscn")

'''Método para traer los mundos'''
func _load_worlds() -> void:
	var url = baseUrlContent + "worlds.json"
	var json_worlds = await ManagerApi.api_content_game.load_json(url)

	var total = json_worlds.size()
	var current = 0

	for world_entry in json_worlds:
		var dir = world_entry.get("dir", "")
		var file = world_entry.get("file", "")
		if dir == "":
			continue

		var entry: Dictionary = {
			"dir": dir,
			"json": ManagerApi.api_content_game.get_world_json(dir, file),
			"characters": baseUrlContent + dir + "/assets/characters/",
			"background": baseUrlContent + dir + "/assets/background/",
			"items": baseUrlContent + dir + "/assets/items/",
			"other": baseUrlContent + dir + "/assets/other/"
		}

		var world_json = await ManagerApi.api_content_game.load_json(entry["json"])
		var world_config: WorldConfig = await ManagerConfig.load_world(world_json, entry)
		entry["world_config"] = world_config

		config.list_worlds.append(entry)

		# Save check
		var id_world = world_config.id_world
		var save_path = "user://savegame_world_%s.tres" % str(id_world)
		if not FileAccess.file_exists(save_path):
			print("No existe save para mundo ", id_world, ", poblando desde config...")
			ManagerGrids.populate_grid_from_config(ManagerGrids.GridType.MAIN)
			ManagerGrids.populate_grid_from_config(ManagerGrids.GridType.INVENTORY)
			ManagerGrids.save_game()
		else:
			print("Save ya existe para mundo ", id_world, ", no se pobla ni guarda")
			
		current += 1
		progress_bar.value = float(current) / float(total) * 100.0
		status_label.text = "Cargando mundo %d de %d..." % [current, total]
		await get_tree().process_frame
