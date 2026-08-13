extends Control
class_name Main

@onready var vboxcontainer : VBoxContainer = $ScrollContainer/VBoxContainer

@onready var btn_open_tutorial : Button = $ButtonTutorial
@onready var modal_tutorial : Tutorial = $Tutorial

func _ready() -> void:
	# Resetear rutas globales
	global.current_world_res = ""
	global.current_world_dir = ""
	global.current_characters_dir = ""
	global.current_backgrounds_dir = ""
	global.current_items_dir = ""
	global.current_other_dir = ""
	ManagerConfig.world_config = null # limpiar referencia

	_create_world_cards()
	
	btn_open_tutorial.pressed.connect(_open_tutorial)

func _create_world_cards() -> void:
	var world_card_scene = preload("res://ui/main/WorldCard.tscn")
	for world_data in global.list_worlds:
		var card = world_card_scene.instantiate()
		vboxcontainer.add_child(card)
		
		# Usar directamente el world_config cacheado
		var world_config: WorldConfig = world_data["world_config"]

		# Asignar rutas para que la señal tenga datos
		card.setup(world_data["world_config"])

		# Conectar señal
		card.world_selected.connect(_on_world_selected)
		

func _on_world_selected(world_config: WorldConfig):
	for world_data in global.list_worlds:
		if world_data["world_config"] == world_config:
			# Actualizar rutas globales desde el entry
			global.current_world_dir = world_data["dir"]
			global.current_characters_dir = world_data["characters"]
			global.current_backgrounds_dir = world_data["background"]
			global.current_items_dir = world_data["items"]
			global.current_other_dir = world_data["other"]

			# Asignar world_config directamente
			ManagerConfig.world_config = world_config
			ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
			get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")
			
			break

	
func _open_tutorial():
	modal_tutorial.visible = true
