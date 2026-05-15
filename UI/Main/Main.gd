extends Node2D
class_name Main

@onready var vboxcontainer : VBoxContainer = $ListWorld/Control/ScrollContainer/MarginContainer/VBoxContainer

func _ready() -> void:
	_create_world_cards()

func _create_world_cards():
	var world_card_scene = preload("res://ui/main/WorldCard.tscn")
	var list_worlds = config.list_worlds
	
	for world_data in config.list_worlds:
		var card = world_card_scene.instantiate()
		
		# Cargar el recurso del mundo
		var world_config: WorldConfig = load(world_data["res"])
		if world_config == null:
			push_error("No se pudo cargar el mundo: " + str(world_data))
			continue
			
		# Asignar datos al WorldCard 
		card.world_name = world_config.name_world
		card.world_texture = world_config.texture_world
		card.world_res = world_data["res"]
		card.world_dir = world_data["dir"]
		card.world_selected.connect(_on_world_selected)
		
		vboxcontainer.add_child(card)


func _on_world_selected(world_path: String):
	print("Seleccionado mundo:", world_path)
	for world_data in config.list_worlds:
		if world_data["res"] == world_path:
			config.current_world_res = world_data["res"]
			config.current_world_dir = world_data["dir"]
			ManagerConfig.load_world(config.current_world_res)
			break
	get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")
