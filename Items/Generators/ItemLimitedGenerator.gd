extends ItemBase
class_name LimitedGenerator 

"""
Esto es para representan los generadores con limite de uso, pero también las cajas que dan recompensas aleatoria
"""

@export var items: Dictionary = {}   # { id : probabilidad } deben de sumar 1
@export var uses_max: int        # cantidad de veces que se puede generar item antes de desaparecer

var uses_current: int = 0

'''Método para inicializar el generador'''
func initialize_runtime() -> void:
	uses_current = uses_max

'''Método que verifica si se puede generar'''
func can_generate() -> bool:
	return uses_current > 0

'''Método para generar items'''
func generate_item() -> ItemBase:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rand_value = rng.randf()
	
	var cumulative := 0.0
	for id in items.keys():  # Al igual que el generador se elije por probabilidad
		cumulative += items[id]
		
		if rand_value <= cumulative:
			uses_current -= 1
			
			if uses_current <= 0:
				return null
				
			var item = Managergrids.world_config.get_item_by_id(id)
			
			if item == null:
				print("generate_item: id no encontrado en world_config: " + id)
				return null
			
			var new_item = item.duplicate(true)
			
			if new_item is ItemGenerator:
				new_item.initialize_runtime()
				
			return new_item
	return null
