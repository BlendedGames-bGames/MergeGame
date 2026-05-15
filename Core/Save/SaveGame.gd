extends Resource
class_name SaveGame

@export var world_id: int

# =========================
# Estado gameplay
# =========================
@export var grid_main_data : Array = []
@export var grid_inventory_data : Array = []

@export var task_data : Array = []
@export var stack_data : Array = []
@export var orders_data : Array = []
