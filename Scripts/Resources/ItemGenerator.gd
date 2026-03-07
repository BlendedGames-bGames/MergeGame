extends ItemBase
class_name ItemGenerator

@export var items: Dictionary = {}   # { ItemBase : probabilidad }
@export var uses_max: int = 3
@export var cooldown_max: float = 60.0   # segundos

var uses_current: int = 0
var cooldown_end_time: float = 0.0   # timestamp absoluto

'''Método para incializar el generador'''
func initialize_runtime() -> void:
	update_state_from_time()
	
	if uses_current <= 0 and cooldown_end_time <= 0:
		uses_current = uses_max
		
'''Método que ve el tiempo de ahora'''
func _now() -> float:
	return Time.get_unix_time_from_system()
	
'''Método para actualizar la recarga'''
func update_state_from_time() -> void:
	if cooldown_end_time <= 0:
		return
	
	var now = _now()
	
	if now >= cooldown_end_time:
		cooldown_end_time = 0
		uses_current = uses_max
		
'''Método que verifica si se está en tiempo de enfriamiento'''
func is_on_cooldown() -> bool:
	update_state_from_time()
	
	if cooldown_end_time <= 0:
		return false
	
	return _now() < cooldown_end_time
	
'''Método que verifica si se puede generar'''
func can_generate() -> bool:
	update_state_from_time()
	
	if is_on_cooldown():
		return false
	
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
	
	if not can_generate():
		print("No puede generar (cooldown o sin usos)")
		return null
	
	var rand_value := randf()
	var cumulative := 0.0
	
	for item in items.keys():
		cumulative += items[item]
		
		if rand_value <= cumulative:
			
			uses_current -= 1
			
			# Si se quedó sin usos → iniciar cooldown
			if uses_current <= 0:
				cooldown_end_time = _now() + cooldown_max
			
			var new_item = item.duplicate(true)
			
			# Si genera otro generador
			if new_item is ItemGenerator:
				new_item.initialize_runtime()
			
			return new_item
	
	return null
