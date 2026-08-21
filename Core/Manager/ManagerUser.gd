extends Node
# Nota: esta como 'ManagerUser'

# SEÑALES para que la UI se entere de los cambios sin preguntar 
signal energy_changed(new_energy)
signal coin_changed(new_coin)
signal level_up(new_level)
signal exp_changed(new_exp)

# VARIABLES con Setters para automatizar señales y límites
@export var max_energy : float = 200.0
@export var ENERGY_RECOVERY : float = 1.0
@export var ENERGY_RECOVERY_TIME : int = 60 # 1 minuto 

var minute_timer : Timer # para enviar el tiempo

var next_energy_time : float = 0.0 
var initialized := false
var batch_start_energy := 0.0
var pending_notices : Array = [] # lista de notificaciones por dar

'''
Para evitar sufrir por cada linea de energia usada, las agrupo antes de guardarlas en sensor logger
'''
var pending_energy := 0.0
var pending_actions := 0

var batch_start_time := ""
var last_event_time := ""


# Métricas de sesión
var total_points_earned : int = 0
var total_points_spent : int = 0
var redemptions_count : int = 0

# Energía regenerada (limitada a max_energy)
var _energy_base : float = 200.0

var energy_base : float:
	get:
		return _energy_base
	set(value):
		_energy_base = clamp(value, 0, max_energy)
		energy_changed.emit(get_total_energy())

# Energía extra (regalos, boosters, recompensas)
var _energy_bonus : float = 0.0

var energy_bonus : float:
	get:
		return _energy_bonus
	set(value):
		_energy_bonus = max(0, value)
		energy_changed.emit(get_total_energy())

var _coin : float = 0.0

var coin : float:
	get:
		return _coin
	set(value):
		_coin = max(0, value) # no se permite dinero negativo
		coin_changed.emit(_coin)

var _exp : float = 0.0

var exp : float:
	get:
		return _exp
	set(value):
		var delta = value - _exp # exp que subio
		_exp = value
		exp_changed.emit(delta)

var _level : int = 1

var level : int:
	get:
		return _level
	set(value):
		if value != _level: # solo si cambia se emite señal
			_level = value
			level_up.emit(_level)
		else:
			_level = value

func _ready():
	load_global()
	initialize()

func initialize():
	if initialized: return
	initialized = true
	_update_energy()

func add_energy(amount: float, from_gift := false):
	_update_energy()
	if from_gift:
		energy_bonus += amount
	else:
		energy_base += amount
	
func subtract_energy(amount: float):
	_update_energy()
	var initial_total = get_total_energy()
	var total = initial_total
	if amount > total:
		amount = total
	var requested_amount = amount
	
	# primero se descuenta bonus
	if energy_bonus > 0:
		var used_bonus = min(amount, energy_bonus)
		energy_bonus -= used_bonus
		amount -= used_bonus
		
	# luego base
	if amount > 0:
		var was_full = energy_base >= max_energy
		energy_base -= amount
		
		if was_full and energy_base < max_energy:
			next_energy_time = Time.get_unix_time_from_system() + ENERGY_RECOVERY_TIME
			
	var final_total = get_total_energy()
	var real_spent = initial_total - final_total
	
	if real_spent <= 0:
		return

	if ManagerSession.is_logged_in and ManagerSession.is_running and ManagerLogger.logger_activate:
		ManagerLogger.log_energy_usage(real_spent, initial_total, final_total)

func add_coin(amount: float):
	coin += amount

func subtract_coin(amount: float):
	coin -= amount

func add_exp(amount: float):
	exp += amount
	pending_notices.append({ "type": "exp", "value": amount })
	_check_level_up()

# --- LÓGICA INTERNA ---
func get_total_energy() -> float:
	return energy_base + energy_bonus
	
func _update_energy():
	# Si el total de energía ya es 100 o más, no regenerar
	if get_total_energy() >= max_energy:
		next_energy_time = 0
		return
		
	var now = Time.get_unix_time_from_system()
	
	# Protección contra saltos de tiempo (hackers o errores de sistema)
	if next_energy_time > now + 86400: 
		next_energy_time = now + ENERGY_RECOVERY_TIME
	
	if energy_base >= max_energy:
		next_energy_time = 0
		return
	
	if next_energy_time <= 0:
		next_energy_time = now + ENERGY_RECOVERY_TIME
		return
	
	if now >= next_energy_time:
		var elapsed = now - next_energy_time
		var ticks = 1 + int(elapsed / ENERGY_RECOVERY_TIME)
		
		energy_base += ticks * ENERGY_RECOVERY # El setter clampeará a max_energy
		next_energy_time += ticks * ENERGY_RECOVERY_TIME

func _check_level_up():
	var required = _exp_required_for_next_level()
	while exp >= required:
		exp -= required
		level += 1
		ManagerAudio.play_sfx(preload("res://assets/sound/sfx/universfield-level-up-05-326133.ogg"))
		pending_notices.append({ "type": "level", "value": level })
		required = _exp_required_for_next_level()

func _exp_required_for_next_level() -> float:
	return 100.0 + (level - 1) * 50.0 

func consume_notices() -> Array:
	var notices = pending_notices.duplicate()
	pending_notices.clear()
	return notices

# --- HELPERS DE TIEMPO PARA UI ---

func time_to_next_energy() -> int:
	_update_energy()
	if energy_base >= max_energy: return 0
	return int(max(0, next_energy_time - Time.get_unix_time_from_system()))

# --- SISTEMA DE GUARDADO ---

func save_global() -> bool:
	if ManagerBenchmark.should_skip_game_save():
		return true
	
	var filename = "user://savegame_global.cfg"  # cambiamos extensión a .cfg
	var config = ConfigFile.new()

	# Guardamos los mismos valores que antes
	config.set_value("global", "user_level", level)
	config.set_value("global", "user_energy_base", energy_base)
	config.set_value("global", "user_energy_bonus", energy_bonus)
	config.set_value("global", "user_coin", coin)
	config.set_value("global", "user_exp", exp)
	config.set_value("global", "user_next_energy_time", int(next_energy_time))

	# Validar existencia
	#if FileAccess.file_exists(filename):
	#	print("Archivo global ya existe, sobrescribiendo...")
	#else:
	#	print("Creando archivo global nuevo...")

	var err = config.save_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err == OK:
		pass
		#print("Datos globales guardados en:", filename)
	else:
		push_error("Error al guardar datos globales: %s" % str(err))

	return err == OK


func load_global() -> void:
	var filename := "user://savegame_global.cfg"

	if not FileAccess.file_exists(filename):
		reset_global_to_default()
		return

	var config = ConfigFile.new()
	var err = config.load_encrypted_pass(filename, global.ENCRYPTION_KEY)
	if err != OK:
		reset_global_to_default()
		return

	# Recuperamos los mismos valores
	level = config.get_value("global", "user_level", 1)
	energy_base = config.get_value("global", "user_energy_base", 100)
	energy_bonus = config.get_value("global", "user_energy_bonus", 0)
	coin = config.get_value("global", "user_coin", 0)
	exp = config.get_value("global", "user_exp", 0)
	next_energy_time = config.get_value("global", "user_next_energy_time", 0)


func reset_global_to_default() -> void:
	level = 1
	energy_base = 200.0
	energy_bonus = 0.0
	coin = 0.0
	exp = 0.0
	next_energy_time = 0.0
	_update_energy()
	print(
		"Estado global reiniciado. Energía total: ",
		energy_base + energy_bonus
	)
