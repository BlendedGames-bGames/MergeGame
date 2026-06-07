extends Node
class_name ManagerNarrative

var save_story_data : SaveStory = null
var current_dialogue : Dictionary

func load_story():
	var world : WorldConfig = ManagerConfig.world_config
	var filename = "user://savestory_world_%s.tres" % str(world.id_world)
	if FileAccess.file_exists(filename):
		save_story_data = ResourceLoader.load(filename) as SaveStory
		if save_story_data:
			print("Historia cargada:", filename)
			return save_story_data
	# Caso inicial
	save_story_data = SaveStory.new()
	save_story_data.world_id = world.id_world
	save_story_data.story_id = world.story_id
	return save_story_data

func save_story():
	if save_story_data == null:
		push_error("No hay datos de historia para guardar")
		return
	
	var world : WorldConfig = ManagerConfig.world_config
	if world == null:
		push_error("No hay world_config cargado para guardar historia")
		return
	
	var filename = "user://savestory_world_%s.tres" % str(world.id_world)
	
	if FileAccess.file_exists(filename):
		print("Archivo de historia ya existe, sobrescribiendo...")
	else:
		print("Creando archivo de historia nuevo...")
	
	var err = ResourceSaver.save(save_story_data, filename)
	if err == OK:
		print("Historia guardada:", filename)
	else:
		push_error("Error al guardar historia: %s" % str(err))
