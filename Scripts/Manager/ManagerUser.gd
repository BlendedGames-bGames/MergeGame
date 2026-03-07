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

# el útlimo tiempo en que se obtuvo energia
var last_energy_timestamp : float = 0.0
var level : int = 1 # nivel del usuario

func _ready() -> void:
	# inicializa tiempo
	if last_energy_timestamp == 0:
		last_energy_timestamp = Time.get_unix_time_from_system()
	_update_energy()

'''Método para obtener la energia del usuario'''
func get_energy() -> float:
	return energy
	
'''Método para obtener las monedas'''
func get_coin() -> float:
	return coin
	
'''Método para sumar energia'''
func add_energy(new_energy: float) -> void:
	_update_energy()
	energy = min(energy + new_energy, max_energy)
	
'''Método para restar energía'''
func subtract_energy(new_energy: float) -> void:
	_update_energy()
	energy = max(energy - new_energy, 0)
	last_energy_timestamp = Time.get_unix_time_from_system()
	
'''Método para sumar al dinero'''
func add_coin(new_coin) -> void:
	coin += new_coin
	
'''Método para restar al dinero'''
func subtract_coin(new_coin) -> void:
	coin -= new_coin
	
'''Método para actualizar la energía según tiempo del sistema'''
func _update_energy() -> void:
	var now = Time.get_unix_time_from_system()
	var elapsed = now - last_energy_timestamp
	
	if energy >= max_energy:
		last_energy_timestamp = now
		return
		
	var recovered_points = int(elapsed / ENERGY_RECOVERY_TIME)
	
	if recovered_points > 0:
		energy = min(
			energy + recovered_points * ENERGY_RECOVERY,
			max_energy
		)
		last_energy_timestamp += recovered_points * ENERGY_RECOVERY_TIME
		
'''Método para obtener el tiempo de energía que falta para la siguiente recarga'''
func time_to_next_energy() -> int:
	_update_energy()
	if energy >= max_energy:
		return 0
	var elapsed = int(Time.get_unix_time_from_system() - last_energy_timestamp)
	return int(ENERGY_RECOVERY_TIME) - (elapsed % ENERGY_RECOVERY_TIME)
	
'''Método que entrega el tiempo de energía para llenarse completamente'''
func time_to_full_energy() -> int:
	_update_energy()
	return int((max_energy - energy) * ENERGY_RECOVERY_TIME)
	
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
func get_level():
	return level
