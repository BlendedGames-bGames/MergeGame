extends Resource
class_name ItemBase

# representa un item de una Grid
'''
Atributos base
nombre: nombre del item
tipo: clasificacion del item
nivel: nivel del item
descripcion: texto que describe el item
icono: icono del item
is_fusion: V puede fusionar, F no puede
precio: precio del item al venderlo
bloqueado: indica si tiene un bloqueo que impide el movimiento
slot_index: posición del item ne Grid
'''
@export var nombre: String;
@export var tipo: String;
@export var nivel: int;
@export var descripcion: String;
@export var icono: Texture2D;
@export var is_fusion: bool
@export var precio: float
@export var bloqueado: bool = false
@export var item_id : String
var slot_index : int = -1

'''Método para obtener nombre'''
func get_item_nombre() -> String:
	return nombre
	
'''Método para obtener tipo'''
func get_item_tipo() -> String:
	return tipo
	
'''Método para obtener nivel'''
func get_item_nivel() -> int:
	return nivel
	
'''Método para obtener descripción'''
func get_item_descripcion() -> String:
	return descripcion
	
'''Método para obtener icono'''
func get_item_icono() -> Texture2D:
	return icono
	
'''Método para obtener la disponibilidad de fusión'''
func get_item_is_fusion() -> bool:
	return is_fusion
	
'''Método para obtener el precio'''
func get_item_precio() -> float:
	return precio
	
'''Método para obtener la posición en Grid'''
func get_item_slot_index() -> int:
	return slot_index

'''Método para obtener el item id'''
func get_item_id():
	return item_id
