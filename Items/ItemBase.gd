@tool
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
@export var bloqueado_completo : bool = false
@export var item_id : String
var slot_index : int = -1

func get_item_nombre() -> String:
	return nombre
	
func get_item_tipo() -> String:
	return tipo
	
func get_item_nivel() -> int:
	return nivel
	
func get_item_descripcion() -> String:
	return descripcion
	
func get_item_icono() -> Texture2D:
	return icono
	
func get_item_is_fusion() -> bool:
	return is_fusion
	
func get_item_precio() -> float:
	return precio
	
func get_item_bloqueado() -> bool:
	return bloqueado

func set_item_bloqueado(bloqueo : bool) -> void:
	bloqueado = bloqueo
	
func get_item_bloqueado_completo() -> bool:
	return bloqueado_completo
	
func set_item_bloqueado_completo(bloqueo : bool) -> void:
	bloqueado_completo = bloqueo
	
'''Método para obtener la posición en Grid'''
func get_item_slot_index() -> int:
	return slot_index
	
func set_item_slot_index(index : int) -> void:
	slot_index = index

func get_item_id():
	return item_id

'''Método que verifica si el item es de tipo generador'''
func is_item_generator() -> bool:
	return self is ItemGenerator
