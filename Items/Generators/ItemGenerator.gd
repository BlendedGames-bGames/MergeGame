extends ItemBase
class_name ItemGenerator

@export var items: Dictionary = {}   # { id : probabilidad } deben de sumar 1
@export var uses_max: int        # cantidad de veces que se puede generar item antes de entrar en enfriamiento
@export var cooldown_max: float  # segundos que dura el enfriamiento

var uses_current: int = 0
var cooldown_end_time: float = 0.0   # timestamp absoluto

'''Método para inicializar el generador'''
func initialize_runtime() -> void:
	update_state_from_time()

	if cooldown_end_time <= 0:
		if uses_current <= 0:
			uses_current = uses_max
		
'''Método que ve el tiempo de ahora'''
func _now() -> float:
	return Time.get_unix_time_from_system()
	
'''Método para actualizar la recarga'''
func update_state_from_time():
	var now = _now()

	# protección contra valores corruptos
	if cooldown_end_time > now + 86400: # más de 1 día en el futuro
		cooldown_end_time = 0
		uses_current = uses_max
		return

	if cooldown_end_time > 0 and now >= cooldown_end_time:
		cooldown_end_time = 0
		uses_current = uses_max
		
	
'''Método que verifica si se puede generar'''
func can_generate() -> bool:
	update_state_from_time()
	return uses_current > 0
	
'''Método que recopila el tiempo restante'''
func get_remaining_cooldown() -> float:
	update_state_from_time()
	
	if cooldown_end_time <= 0:
		return 0.0
	
	return max(0.0, cooldown_end_time - _now())
	
'''Método para generar items'''
func generate_item() -> ItemBase:
	update_state_from_time()

	if uses_current <= 0:
		print("En enfriamiento. Tiempo restante:", get_remaining_cooldown())
		return null

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rand_value = rng.randf()
	
	var cumulative := 0.0
	for id in items.keys():
		cumulative += items[id]
		
		if rand_value <= cumulative:
			
			uses_current -= 1
			
			if uses_current <= 0:
				cooldown_end_time = _now() + cooldown_max
				
			var item = Managergrids.world_config.get_item_by_id(id)
			
			if item == null:
				print("generate_item: id no encontrado en world_config: " + id)
				return null
			
			var new_item = item.duplicate(true)
			
			if new_item is ItemGenerator:
				new_item.initialize_runtime()
				
			return new_item
			
	return null
