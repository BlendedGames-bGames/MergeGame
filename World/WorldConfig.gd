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

# Textures de grid
@export var texture_slot : Texture2D
@export var bloqueo_parcial : Texture2D
@export var bloqueo_completo : Texture2D

# Personajes para pedir pedidos y de la historia
@export var list_characters : Array[CharacterData]

# Metadata de la historia
@export var story_id : int
@export var reward_config : RewardConfig

'''Método para traer un item'''
func get_item_by_id(id: String) -> ItemBase:
	return item_db.get(id, null)

'''Método para traer la regla de fusión'''
func get_fusion_rules() -> Dictionary:
	return fusion_config.rules_fusion
