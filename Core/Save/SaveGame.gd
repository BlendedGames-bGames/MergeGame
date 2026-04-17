extends Resource
class_name SaveGame

# Datos de grillas y tareas
@export var grid_main_data : Array = []
@export var grid_inventory_data : Array = []
@export var task_data : Array = []
@export var stack_data : Array = []

# Datos de la historia de ese world
@export var current_scene_index: int = 0
@export var current_dialogue_index: int = 0
