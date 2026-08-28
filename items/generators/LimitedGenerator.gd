extends ItemBase
class_name LimitedGenerator 

"""
Esto es para representan los generadores con limite de uso, pero también las cajas que dan recompensas aleatoria
"""

@export var items: Array[GeneratorProb] = []   # { id : probabilidad } deben de sumar 1
@export var uses_max: int        # cantidad de veces que se puede generar item antes de desaparecer
@export var category_chain : Array = []

var uses_current: int = 0

'''Método para inicializar el generador'''
func initialize_runtime() -> void:
	uses_current = uses_max

'''Método que verifica si se puede generar'''
func can_generate() -> bool: 
	return uses_current > 0 and Manageruser.get_total_energy() > 0

'''Método para generar items'''
func generate_item() -> ItemBase:
	if uses_current <= 0:
		return null
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rand_value = rng.randf()
	var cumulative := 0.0
	for gen_item in items:
		cumulative += gen_item.prob
		if rand_value <= cumulative:
			var item = ManagerConfig.world_config.get_item_by_id(gen_item.id)
			if item == null:
				print("generate_item: id no encontrado en world_config: " + gen_item.id)
				return null
			var new_item = item.duplicate(true) as ItemBase
			if new_item is ItemGenerator:
				new_item.initialize_runtime()
			uses_current -= 1
			return new_item
	return null
