extends Node
class_name ManagerNarrative

var save_story_data : SaveStory = null
var current_dialogue : Dictionary

func load_story() -> SaveStory:
	var world : WorldConfig = ManagerConfig.world_config
	var filename = "user://savestory_world_%s.cfg" % str(world.id_world)

	save_story_data = SaveStory.new()

	if FileAccess.file_exists(filename):
		var config = ConfigFile.new()
		var err = config.load_encrypted_pass(
			filename,
			global.ENCRYPTION_KEY
		)

		if err == OK:
			save_story_data.world_id = int(
				config.get_value(
					"story",
					"world_id",
					world.id_world
				)
			)

			save_story_data.story_id = int(
				config.get_value(
					"story",
					"story_id",
					world.story_id
				)
			)

			save_story_data.current_scene_id = int(
				config.get_value(
					"story",
					"current_scene_id",
					-1
				)
			)

			save_story_data.current_background = String(
				config.get_value(
					"story",
					"current_background",
					""
				)
			)

			save_story_data.pending_exp = float(
				config.get_value(
					"story",
					"pending_exp",
					0.0
				)
			)

			save_story_data.pending_coins_required = int(
				config.get_value(
					"story",
					"pending_coins_required",
					0
				)
			)

			var loaded_rewards : Array = config.get_value(
				"story",
				"pending_rewards_id",
				[]
			)

			save_story_data.pending_rewards_id.clear()

			for reward_id in loaded_rewards:
				save_story_data.pending_rewards_id.append(
					String(reward_id)
				)

			save_story_data.pending_scene_id = int(
				config.get_value(
					"story",
					"pending_scene_id",
					-1
				)
			)

			save_story_data.pending_story_id = int(
				config.get_value(
					"story",
					"pending_story_id",
					-1
				)
			)

			print(
				"Historia cargada: ",
				filename,
				" escena actual: ",
				save_story_data.current_scene_id
			)

			return save_story_data

	# Primera vez
	save_story_data.world_id = world.id_world
	save_story_data.story_id = world.story_id
	save_story_data.current_scene_id = -1

	return save_story_data


func save_story() -> void:
	if save_story_data == null:
		push_error("No hay datos de historia para guardar")
		return

	var world : WorldConfig = ManagerConfig.world_config
	if world == null:
		push_error(
			"No hay world_config cargado para guardar historia"
		)
		return

	var filename = "user://savestory_world_%s.cfg" % str(
		world.id_world
	)

	var config = ConfigFile.new()

	config.set_value(
		"story",
		"world_id",
		save_story_data.world_id
	)

	config.set_value(
		"story",
		"story_id",
		save_story_data.story_id
	)

	config.set_value(
		"story",
		"current_scene_id",
		save_story_data.current_scene_id
	)

	config.set_value(
		"story",
		"current_background",
		save_story_data.current_background
	)

	config.set_value(
		"story",
		"pending_exp",
		save_story_data.pending_exp
	)

	config.set_value(
		"story",
		"pending_coins_required",
		save_story_data.pending_coins_required
	)

	config.set_value(
		"story",
		"pending_rewards_id",
		save_story_data.pending_rewards_id
	)

	config.set_value(
		"story",
		"pending_scene_id",
		save_story_data.pending_scene_id
	)

	config.set_value(
		"story",
		"pending_story_id",
		save_story_data.pending_story_id
	)

	var err = config.save_encrypted_pass(
		filename,
		global.ENCRYPTION_KEY
	)

	if err == OK:
		print(
			"Historia guardada: ",
			filename,
			" escena actual: ",
			save_story_data.current_scene_id
		)
	else:
		push_error(
			"Error al guardar historia: %s"
			% str(err)
		)
