extends Control
class_name Loading

@onready var progress_bar: ProgressBar = $VBoxContainer/ProgressBar
@onready var status_label: Label = $VBoxContainer/StatusLabel

var baseUrlContent = "https://aracelyu.github.io/game-world-data/"

func _ready() -> void:
	progress_bar.value = 0
	status_label.text = "Cargando mundos..."
	await _convertir_tres_cfs()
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

		global.list_worlds.append(entry)

		# Save check
		var id_world = world_config.id_world
		var save_path = "user://savegame_world_%s.cfg" % str(id_world)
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


func _convertir_tres_cfs():
	# --- Global ---
	var old_global := "user://savegame_global.tres"
	var new_global := "user://savegame_global.cfg"
	if FileAccess.file_exists(old_global) and not FileAccess.file_exists(new_global):
		var save := ResourceLoader.load(old_global) as SaveGlobal
		if save:
			var config = ConfigFile.new()
			config.set_value("global", "user_level", save.user_level)
			config.set_value("global", "user_energy_base", save.user_energy_base)
			config.set_value("global", "user_energy_bonus", save.user_energy_bonus)
			config.set_value("global", "user_coin", save.user_coin)
			config.set_value("global", "user_exp", save.user_exp)
			config.set_value("global", "user_next_energy_time", save.user_next_energy_time)
			var err = config.save_encrypted_pass(new_global, global.ENCRYPTION_KEY)
			if err == OK:
				print("Migrado save global a .cfg")

	# --- Worlds ---
	for id_world in [1, 2, 3]:
		var old_world := "user://savegame_world_%s.tres" % str(id_world)
		var new_world := "user://savegame_world_%s.cfg" % str(id_world)
		if FileAccess.file_exists(old_world) and not FileAccess.file_exists(new_world):
			var save := ResourceLoader.load(old_world) as SaveGame
			if save:
				var config = ConfigFile.new()
				config.set_value("save", "world_id", save.world_id)
				config.set_value("save", "grid_main_data", save.grid_main_data)
				config.set_value("save", "grid_inventory_data", save.grid_inventory_data)
				config.set_value("save", "stack_data", save.stack_data)
				config.set_value("save", "orders_data", save.orders_data)
				var err = config.save_encrypted_pass(new_world, global.ENCRYPTION_KEY)
				if err == OK:
					print("Migrado save de mundo %s a .cfg" % str(id_world))

	# --- Story ---
	for id_world in [1, 2, 3]:
		var old_story := "user://savestory_world_%s.tres" % str(id_world)
		var new_story := "user://savestory_world_%s.cfg" % str(id_world)
		if FileAccess.file_exists(old_story) and not FileAccess.file_exists(new_story):
			var save := ResourceLoader.load(old_story) as SaveStory
			if save:
				var config = ConfigFile.new()
				config.set_value("story", "world_id", save.world_id)
				config.set_value("story", "story_id", save.story_id)
				config.set_value("story", "current_scene_id", save.current_scene_id)
				config.set_value("story", "current_background", save.current_background)
				config.set_value("story", "pending_exp", save.pending_exp)
				config.set_value("story", "pending_coins_required", save.pending_coins_required)
				config.set_value("story", "pending_rewards_id", save.pending_rewards_id)
				config.set_value("story", "pending_scene_id", save.pending_scene_id)
				config.set_value("story", "pending_story_id", save.pending_story_id)
				var err = config.save_encrypted_pass(new_story, global.ENCRYPTION_KEY)
				if err == OK:
					print("Migrada historia de mundo %s a .cfg" % str(id_world))

	# --- Logger ---
	var old_logger := "user://save_logger.tres"
	var new_logger := "user://save_logger.cfg"
	if FileAccess.file_exists(old_logger) and not FileAccess.file_exists(new_logger):
		var save := ResourceLoader.load(old_logger) as SaveLogger
		if save:
			var config = ConfigFile.new()
			config.set_value("logger", "pending_energy", save.pending_energy)
			config.set_value("logger", "pending_actions", save.pending_actions)
			config.set_value("logger", "batch_start_energy", save.batch_start_energy)
			config.set_value("logger", "batch_start_time", save.batch_start_time)
			config.set_value("logger", "total_points_earned", save.total_points_earned)
			config.set_value("logger", "total_points_spent", save.total_points_spent)
			config.set_value("logger", "redemptions_count", save.redemptions_count)
			var err = config.save_encrypted_pass(new_logger, global.ENCRYPTION_KEY)
			if err == OK:
				print("Migrado logger a .cfg")
