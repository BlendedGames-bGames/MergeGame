extends Resource
class_name SaveLogger

# Variables de Logger
@export var pending_energy : float = 0.0
@export var pending_actions : int = 0
@export var batch_start_energy : float = 0.0
@export var batch_start_time : String = ""

# Variables de Sesión (Puntos LSG)
@export var total_points_earned : int = 0
@export var total_points_spent : int = 0
@export var redemptions_count : int = 0
