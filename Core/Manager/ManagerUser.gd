extends Node
class_name ManagerUser

# señales
signal level_up(new_level)

# Variables de editor
@export var energy : float = 100.0 # con la que empiezas
@export var coin : float = 0.0
@export var max_energy : float = 100.0 # puede aumentar con el tiempo
@export var ENERGY_RECOVERY : float = 1.0
@export var ENERGY_RECOVERY_TIME : int = 5 # segundos por punto
@export var exp : float = 0.0 # experiencia actual

var next_energy_time : float = 0.0 # el último tiempo en que se obtuvo energia
var level : int = 1 # nivel del usuario
var initialized := false

func initialize():
	if initialized:
		return
		
	initialized = true
	_update_energy()


'''Método para obtener la energia del usuario'''
func get_energy() -> float:
	return energy
	
func set_energy(new_energy : float):
	energy = new_energy
	
'''Método para obtener las monedas'''
func get_coin() -> float:
	return coin
	
func set_coin(new_coin : float):
	coin = new_coin
	
'''Método para sumar energia'''
func add_energy(new_energy: float) -> void:
	_update_energy()
	energy = min(energy + new_energy, max_energy)
	
'''Método para restar energía'''
func subtract_energy(new_energy: float) -> void:
	_update_energy()
	var was_full = energy >= max_energy
	
	energy = max(energy - new_energy, 0)
	
	if was_full and energy < max_energy:
		next_energy_time = Time.get_unix_time_from_system() + ENERGY_RECOVERY_TIME
	
'''Método para sumar al dinero'''
func add_coin(new_coin) -> void:
	coin += new_coin
	
'''Método para restar al dinero'''
func subtract_coin(new_coin) -> void:
	coin -= new_coin
	
'''Método para actualizar la energía según tiempo del sistema'''
func _update_energy() -> void:
	var now = Time.get_unix_time_from_system()
	
	# 🔥 PROTECCIÓN contra tiempo corrupto (igual que generadores)
	if next_energy_time > now + 86400: # más de 1 día en el futuro
		next_energy_time = now + ENERGY_RECOVERY_TIME
	
	if energy >= max_energy:
		next_energy_time = 0
		return
	
	# inicializar si no existe
	if next_energy_time <= 0:
		next_energy_time = now + ENERGY_RECOVERY_TIME
		return
	
	# avanzar energía si corresponde
	if now >= next_energy_time:
		var elapsed = now - next_energy_time
		var ticks = 1 + int(elapsed / ENERGY_RECOVERY_TIME)
		
		energy = min(
			energy + ticks * ENERGY_RECOVERY,
			max_energy
		)
		
		next_energy_time += ticks * ENERGY_RECOVERY_TIME
	
func set_next_energy_time(t: float):
	var now = Time.get_unix_time_from_system()
	
	if t <= 0:
		next_energy_time = now + ENERGY_RECOVERY_TIME
	elif t > now + 86400:
		next_energy_time = now + ENERGY_RECOVERY_TIME
	else:
		next_energy_time = t
	
'''Método para obtener el tiempo de energía que falta para la siguiente recarga'''
func time_to_next_energy() -> int:
	_update_energy()
	
	if energy >= max_energy:
		return 0
	
	return int(max(0, next_energy_time - Time.get_unix_time_from_system()))
	
'''Método que entrega el tiempo de energía para llenarse completamente'''
func time_to_full_energy() -> int:
	_update_energy()
	return int((max_energy - energy) * ENERGY_RECOVERY_TIME)
	
func set_exp(new_exp : float):
	exp = new_exp
	
func get_exp():
	return exp
	
'''Método para añadir exp'''
func add_exp(amount: float) -> void:
	exp += amount
	_check_level_up()

'''Método que verifica si se sube de nivel'''
func _check_level_up() -> void:
	var required = _exp_required_for_next_level()
	while exp >= required:
		exp -= required
		level += 1
		emit_signal("level_up", level)
		required = _exp_required_for_next_level()
		
'''Método que entrega la formula para al subida de nivel'''
func _exp_required_for_next_level() -> float:
	return 100 + (level - 1) * 50
	
'''Método para obtener el nivel'''
func get_level() -> int:
	return level
	
func set_level(new_level : int):
	level = new_level

func save_global():
	var save := SaveGlobal.new()
	save.user_level = get_level()
	save.user_energy = get_energy()
	save.user_coin = get_coin()
	save.user_exp = get_exp()
	save.user_next_energy_time = next_energy_time
	
	ResourceSaver.save(save, "user://savegame_global.tres")
	print("Datos globales guardados")
	
func load_global():
	if not FileAccess.file_exists("user://savegame_global.tres"):
		print("No hay save global")
		return
		
	var save: SaveGlobal = load("user://savegame_global.tres")
	set_level(save.user_level)
	set_energy(save.user_energy)
	set_coin(save.user_coin)
	set_exp(save.user_exp)
	set_next_energy_time(save.user_next_energy_time)
	_update_energy()
	print("Datos globales cargados")
