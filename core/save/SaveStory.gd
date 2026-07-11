extends Resource
class_name SaveStory

@export var story_id: int
@export var world_id: int

# =========================
# Progreso narrativo
# =========================
@export var current_scene_id: int = -1

#=============
# Recompensa pendiente (aún no se recibe, deberia de ser la recompensa actual?)
@export var pending_exp : float = 0
@export var pending_coins_required : int = 0
@export var pending_rewards_id : Array[String] = []
@export var pending_scene_id : int = -1
@export var pending_story_id : int = -1

#============================
# Background de escena final
@export var current_background : String = ""
