extends Node
# Nota: esta como 'ManagerUser'

# SEÑALES para que la UI se entere de los cambios sin preguntar 
signal energy_changed(new_energy)
signal coin_changed(new_coin)
signal level_up(new_level)
signal exp_changed(new_exp)

# VARIABLES con Setters para automatizar señales y límites
@export var max_energy : float = 100.0
@export var ENERGY_RECOVERY : float = 1.0
@export var ENERGY_RECOVERY_TIME : int = 120 

var next_energy_time : float = 0.0 
var initialized := false

var energy : float = 100.0:
	set(value):
		energy = clamp(value, 0, max_energy)
		energy_changed.emit(energy)

var coin : float = 0.0:
	set(value):
		coin = max(0, value) # Evita dinero negativo
		coin_changed.emit(coin)

var exp : float = 0.0:
	set(value):
		var delta = value - exp # experiencia que subio
		exp = value
		exp_changed.emit(delta)

var level : int = 1:
	set(value):
		if value != level: # solo si cambia
			level = value
			level_up.emit(level)
		else:
			level = value

func _ready():
	load_global()
	initialize()

func initialize():
	if initialized: return
	initialized = true
	_update_energy()

func add_energy(amount: float):
	_update_energy()
	energy += amount

func subtract_energy(amount: float):
	_update_energy()
	var was_full = energy >= max_energy
	energy -= amount
	
	if was_full and energy < max_energy:
		next_energy_time = Time.get_unix_time_from_system() + ENERGY_RECOVERY_TIME

func add_coin(amount: float):
	coin += amount

func subtract_coin(amount: float):
	coin -= amount

func add_exp(amount: float):
	exp += amount
	_check_level_up()

# --- LÓGICA INTERNA ---
func _update_energy():
	var now = Time.get_unix_time_from_system()
	
	# Protección contra saltos de tiempo (hackers o errores de sistema)
	if next_energy_time > now + 86400: 
		next_energy_time = now + ENERGY_RECOVERY_TIME
	
	if energy >= max_energy:
		next_energy_time = 0
		return
	
	if next_energy_time <= 0:
		next_energy_time = now + ENERGY_RECOVERY_TIME
		return
	
	if now >= next_energy_time:
		var elapsed = now - next_energy_time
		var ticks = 1 + int(elapsed / ENERGY_RECOVERY_TIME)
		
		energy += ticks * ENERGY_RECOVERY # El setter clampeará a max_energy
		next_energy_time += ticks * ENERGY_RECOVERY_TIME

func _check_level_up():
	var required = _exp_required_for_next_level()
	while exp >= required:
		exp -= required
		level += 1
		required = _exp_required_for_next_level()

func _exp_required_for_next_level() -> float:
	return 100.0 + (level - 1) * 50.0 

# --- HELPERS DE TIEMPO PARA UI ---

func time_to_next_energy() -> int:
	_update_energy()
	if energy >= max_energy: return 0
	return int(max(0, next_energy_time - Time.get_unix_time_from_system()))

# --- SISTEMA DE GUARDADO ---

func save_global():
	var save := SaveGlobal.new()
	save.user_level = level
	save.user_energy = energy
	save.user_coin = coin
	save.user_exp = exp
	save.user_next_energy_time = int(next_energy_time)
	
	ResourceSaver.save(save, "user://savegame_global.tres")
	print("Datos guardados")

func load_global():
	var save = load("user://savegame_global.tres") as SaveGlobal
	
	if not save:
		energy = 100.0
		coin = 0.0
		level = 1
		next_energy_time = 0.0
		return
		
	level = save.user_level
	energy = save.user_energy
	coin = save.user_coin
	exp = save.user_exp
	# Usar @default si el valor del save es inválido
	next_energy_time = float(save.user_next_energy_time) if save.user_next_energy_time else 0.0
	
	_update_energy()
