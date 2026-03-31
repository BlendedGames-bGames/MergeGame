extends Resource
class_name SaveGame

# Datos de grillas y tareas
@export var grid_main_data : Array = []
@export var grid_inventory_data : Array = []
@export var task_data : Array = []
@export var stack_data : Array = []

# Datos del usuario
@export var user_level : int
@export var user_energy : float
@export var user_coin : float
@export var user_exp : float
@export var user_next_energy_time : float
