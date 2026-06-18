extends Control
class_name Main

@onready var vboxcontainer : VBoxContainer = $ScrollContainer/VBoxContainer

func _ready() -> void:
	config.current_world_res = ""
	config.current_world_dir = ""
	config.current_characters_dir = ""
	config.current_backgrounds_dir = ""
	config.current_items_dir = ""
	config.current_other_dir = ""
	ManagerConfig.world_config = null # limpiar referencia
	_create_world_cards()

func _create_world_cards():
	var world_card_scene = preload("res://ui/main/WorldCard.tscn")
	for world_data in config.list_worlds:
		var card = world_card_scene.instantiate()
		var world_config: WorldConfig = null
		
		# Cargar según tipo
		if world_data.get("type", "") == "json":
			var loader = WorldConfigLoader.new()
			world_config = loader.load_world(world_data["json"], world_data)
		else:
			world_config = load(world_data.get("res", ""))
			
		if world_config == null:
			push_error("No se pudo cargar el mundo: " + str(world_data))
			continue
			
		# Asignar datos al card
		card.world_name = world_config.name_world
		card.world_texture = world_config.texture_world
		
		# Asignar rutas para que la señal tenga datos
		card.world_res = world_data.get("res", world_data.get("json", ""))
		card.world_dir = world_data["dir"]
		
		# Conectar señal
		card.world_selected.connect(_on_world_selected)
		vboxcontainer.add_child(card)

func _on_world_selected(world_path: String):
	for world_data in config.list_worlds:
		if (world_data.has("res") and world_data["res"] == world_path) \
		or (world_data.has("json") and world_data["json"] == world_path):

			# Actualizar rutas globales
			config.current_world_res = world_data.get("res", world_data.get("json", ""))
			config.current_world_dir = world_data["dir"]
			config.current_characters_dir = world_data["characters"]
			config.current_backgrounds_dir = world_data["background"]
			config.current_items_dir = world_data["items"]
			config.current_other_dir = world_data["other"]

			# Cargar según tipo
			if world_data.has("res"):
				ManagerConfig.load_world(world_data["res"], world_data)
			else:
				var loader = WorldConfigLoader.new()
				ManagerConfig.world_config = loader.load_world(world_data["json"], world_data)
			break

	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")
