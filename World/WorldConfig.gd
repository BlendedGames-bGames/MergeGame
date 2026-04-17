extends Resource
class_name WorldConfig

'''
Configuración inicial del mundo, incluyendo que items habrá en la grilla y su posición

Nota: se podría cambiar aquí también configuraciones como que narrativa usar o los items
arreglados en el aspecto visual :v

'''

# MAIN
@export var item_db: Dictionary # id -> ItemBase
@export var grid_main_layout: Array # {"slot": 0, "id": "generador1", "bloqueado": false}
@export var grid_inventory_layout: Array = [] # por si acaso, pero en realidad empiezan vacios
@export var fusion_config: FusionConfig

# dimensiones
@export var grid_main_ancho: int = 16
@export var grid_main_largo: int = 4
@export var grid_inventory_ancho: int = 5
@export var grid_inventory_largo: int = 4

# Metadata del world
@export var id_world : int = 1
@export var texture_world : Texture2D
@export var name_world : String

@export var current_scene_index : int = 0 # define escena en la que se esta
@export var current_dialogue_index : int = 0 # define el nodo de dialogo en el que esta

# Textures de grid
@export var texture_slot : Texture2D
@export var bloqueo_parcial : Texture2D
@export var bloqueo_completo : Texture2D

# Historia del World asociada
@export var story_world : StoryScenes

'''Método para traer un item'''
func get_item_by_id(id: String) -> ItemBase:
	return item_db.get(id, null)

'''Método para traer la regla de fusión'''
func get_fusion_rules() -> Dictionary:
	return fusion_config.rules_fusion
	
func get_story_scene(nro_escena : int) -> SceneData:
	if story_world == null or story_world.escenas.is_empty():
		push_error("No hay escenas definidas en el mundo: " + name_world)
		return null
		
	if nro_escena < 0 or nro_escena >= story_world.escenas.size():
		print("Nro de escena: ", nro_escena, " no existe en mundo: ", name_world)
		return null
		 
	return story_world.escenas[nro_escena]
	
func get_current_scene_index() -> int:
	return current_scene_index
	
func set_current_scene_index(nro_escena : int) -> void:
	current_scene_index = nro_escena
