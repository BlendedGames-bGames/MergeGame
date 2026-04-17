extends Resource
class_name SceneData

"""
Define lo necesario para la escena
"""

@export var nombre_archivo: String
@export var recompensas: Array[String] = [] # id de los items
@export var experiencia: float = 0
@export var costo_coin: int = 0
