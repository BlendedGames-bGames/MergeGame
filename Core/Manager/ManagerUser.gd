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
var _energy_base : float = 100.0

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
	ManagerSession.app_paused.connect(_send_energy_log)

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

	if ManagerSession.is_logged_in and ManagerSession.is_running:
		# iniciar lote
		if pending_energy <= 0:
			batch_start_time = _current_iso8601()
			batch_start_energy = initial_total
		pending_energy += real_spent
		pending_actions += 1
		last_event_time = _current_iso8601()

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

func save_global():
	var filename = "user://savegame_global.tres"
	var save := SaveGlobal.new()
	save.user_level = level
	save.user_energy_base = energy_base
	save.user_energy_bonus = energy_bonus
	save.user_coin = coin
	save.user_exp = exp
	save.user_next_energy_time = int(next_energy_time)
	
	# Validar existencia
	if FileAccess.file_exists(filename):
		print("Archivo global ya existe, sobrescribiendo...")
	else:
		print("Creando archivo global nuevo...")
	
	var err = ResourceSaver.save(save, filename)
	if err == OK:
		print("Datos globales guardados en:", filename)
	else:
		push_error("Error al guardar datos globales: %s" % str(err))


func load_global():
	var save = load("user://savegame_global.tres") as SaveGlobal
	
	if not save:
		energy_base = 100.0
		energy_bonus = 0.0
		coin = 0.0
		level = 1
		next_energy_time = 0.0
		return
		
	level = save.user_level
	energy_base = save.user_energy_base
	energy_bonus = save.user_energy_bonus
	coin = save.user_coin
	exp = save.user_exp
	# Usar @default si el valor del save es inválido
	next_energy_time = float(save.user_next_energy_time) if save.user_next_energy_time else 0.0
	
	_update_energy()

# --- ESCRIBIR USO DE ENERGIA ---
func _write_log(message: String):
	var date_str = Time.get_date_string_from_system()
	var dir_path = "user://logs"
	var file_path = "%s/logs_%s.txt" % [dir_path, date_str]

	# Crear carpeta si no existe
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("logs"):
		dir.make_dir("logs")

	# Abrir archivo
	var file = FileAccess.open(file_path, FileAccess.READ_WRITE)

	# Si no existe, crear
	if file == null:
		file = FileAccess.open(file_path, FileAccess.WRITE)

	if file:
		file.seek_end()
		var timestamp = Time.get_datetime_string_from_system()
		file.store_line("[%s] %s" % [timestamp, message])
		file.close()

func _flush_energy_log() -> Dictionary:
	if pending_energy <= 0:
		# No se gastó energía, no hay nada que enviar
		return {}

	# Guardar valores antes de resetear
	var flush_energy = pending_energy
	var flush_actions = pending_actions
	var flush_start = batch_start_time if batch_start_time != "" else _current_iso8601()
	var flush_end = last_event_time if last_event_time != "" else _current_iso8601()
	var flush_initial = batch_start_energy

	# Reset inmediato
	pending_energy = 0
	pending_actions = 0
	batch_start_time = ""
	last_event_time = ""
	batch_start_energy = 0.0

	var final_energy = get_total_energy()

	# Mensaje para log local
	var message = (
		"Uso acumulado de energía | "
		+ "Desde: %s | "
		+ "Hasta: %s | "
		+ "Acciones: %s | "
		+ "Energía usada: %s | "
		+ "Energía inicial: %s | "
		+ "Energía final: %s"
	) % [
		flush_start,
		flush_end,
		flush_actions,
		flush_energy,
		flush_initial,
		final_energy
	]

	_write_log(message)

	# Construir cuerpo JSON para enviar al servidor
	var raw_log := {
		"events": [
			{
				"type": "energy_used",
				"timestamp": flush_start,
				"data": {
					"amount": flush_energy,
					"actions": flush_actions,
					"initial": flush_initial,
					"final": final_energy
				}
			},
			{
				"type": "energy_log_end",
				"timestamp": flush_end,
				"data": {}
			}
		],
		"summary": {
			"total_energy_used": flush_energy,
			"total_actions": flush_actions
		},
		"session_start": flush_start,
		"session_end": flush_end
	}

	return raw_log


func _send_energy_log():
	print("Se entra a enviar log")
	var raw_log = _flush_energy_log()
	if raw_log.is_empty():
		print("No se gastó energía, no se envía nada al servidor")
		return

	var payload = {
		"player_id": ManagerSession.user_data.get("id_players", -1),
		"videogame_id": config.ID_GAME,
		"session_start": raw_log.get("session_start", _current_iso8601()), # si no hay nada solo se envia la fecha de ahora
		"session_end": raw_log.get("session_end", _current_iso8601()),
		"mod_version": config.VERSION,
		"total_points_earned": total_points_earned,
		"total_points_spent": total_points_spent,
		"redemptions_count": redemptions_count,
		"experiment_tag": "LSG_C1_T1_CV",
		"raw_log": {
			"events": raw_log["events"],
			"summary": raw_log["summary"]
		}
	}

	if ManagerSession.user_data.get("id_players", -1) != -1:
		print("Se cumplen condiciones para enviar a log")
		ManagerApi.api_core.post_game_log(payload, ManagerSession.get_token())


'''Método auxiliar para tener el formato de fecha'''
func _current_iso8601() -> String:
	var now = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02dT%02d:%02d:%02d" % [
		now.year, now.month, now.day,
		now.hour, now.minute, now.second
	]

func reset_session_metrics():
	total_points_earned = 0
	total_points_spent = 0
	redemptions_count = 0
