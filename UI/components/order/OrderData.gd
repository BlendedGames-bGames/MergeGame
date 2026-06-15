extends Resource
class_name OrderData

'''representa un orden'''

@export var order_id: String
@export var items_required: Array[String] # IDs de los items
@export var reward_coins: int
@export var customer_texture: Texture2D # Para saber qué personaje mostrar
@export var customer_id: String # id del personaje de la textura
@export var difficulty : int # número de dificultad
