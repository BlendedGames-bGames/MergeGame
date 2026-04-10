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
@export var fusion_config: FusionConfig


@export var world_data : WorldData
@export var current_scene_index := 0 # define la primera escena
@export var current_dialogue_index := 0 # define el primer dialogo

'''Método para traer un item'''
func get_item_by_id(id: String) -> ItemBase:
	return item_db.get(id, null)

'''Método para traer la regla de fusión'''
func get_fusion_rules() -> Dictionary:
	return fusion_config.rules_fusion
