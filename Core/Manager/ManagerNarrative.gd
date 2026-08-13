extends Node
class_name ManagerNarrative

var save_story_data : SaveStory = null
var current_dialogue : Dictionary

func load_story() -> SaveStory:
	var world : WorldConfig = ManagerConfig.world_config
	var filename = "user://savestory_world_%s.cfg" % str(world.id_world)

	if FileAccess.file_exists(filename):
		var config = ConfigFile.new()
		var err = config.load_encrypted_pass(filename, global.ENCRYPTION_KEY)
		if err == OK:
			save_story_data = SaveStory.new()
			save_story_data.world_id = config.get_value("story", "world_id", world.id_world)
			save_story_data.story_id = config.get_value("story", "story_id", world.story_id)
			print("Historia cargada:", filename)
			return save_story_data

	# Caso inicial
	save_story_data = SaveStory.new()
	save_story_data.world_id = world.id_world
	save_story_data.story_id = world.story_id
	return save_story_data


func save_story() -> void:
	if save_story_data == null:
		push_error("No hay datos de historia para guardar")
		return
	
	var world : WorldConfig = ManagerConfig.world_config
	if world == null:
		push_error("No hay world_config cargado para guardar historia")
		return
	
	var filename = "user://savestory_world_%s.cfg" % str(world.id_world)

	if FileAccess.file_exists(filename):
		print("Archivo de historia ya existe, sobrescribiendo...")
	else:
		print("Creando archivo de historia nuevo...")

	var config = ConfigFile.new()
	config.set_value("story", "world_id", save_story_data.world_id)
	config.set_value("story", "story_id", save_story_data.story_id)

	var err = config.save_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err == OK:
		print("Historia guardada:", filename)
	else:
		push_error("Error al guardar historia: %s" % str(err))
