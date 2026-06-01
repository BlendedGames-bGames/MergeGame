extends Resource
class_name AnimatedObjectConfig

@export var id: String             # id del objeto 
@export var src: String            # ruta al SpriteFrames o imagen
@export var position: Vector2      # posición en pantalla
@export var scale: Vector2 = Vector2.ONE  # opcional, tamaño
@export var z_index: int = 0       # opcional, orden de render
# en que parte de la historia aparece este objeto, verlo con más detalle
@export var chapter: int = -1
@export var scene : int = -1
