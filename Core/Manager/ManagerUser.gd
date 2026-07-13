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
	_setup_minute_timer()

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
func _write_csv_log(row_data: PackedStringArray):
	var date_str = Time.get_date_string_from_system()
	var dir_path = "user://game_logs"  # Carpeta personalizada para logs del juego
	
	# Crear el directorio si no existe
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("game_logs"):
		dir.make_dir("game_logs")
	
	var file_path = "%s/logs_%s.csv" % [dir_path, date_str]

	# Verificar si el archivo ya existe antes de abrirlo para saber si ponemos cabeceras
	var file_exists = FileAccess.file_exists(file_path)
	
	var file = FileAccess.open(file_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(file_path, FileAccess.WRITE)

	if file:
		file.seek_end()
		# Si el archivo está vacío, escribimos cabeceras claras
		if file.get_length() == 0:
			var headers = PackedStringArray([
				"Registro_Local", 
				"Sesion_Inicio", 
				"Sesion_Fin", 
				"Acciones", 
				"Energia_Usada", 
				"Puntos_Ganados", 
				"Puntos_Gastados", 
				"Redenciones"
			])
			file.store_csv_line(headers)
		
		file.store_csv_line(row_data)
		file.close()

func _capture_log_snapshot() -> Dictionary:
	# Se recopilan valores actuales
	var snapshot = {
		"energy": pending_energy,
		"actions": pending_actions,
		"start": batch_start_time if batch_start_time != "" else _current_iso8601(),
		"end": last_event_time if last_event_time != "" else _current_iso8601(),
		"initial_energy": batch_start_energy,
		"final_energy": get_total_energy(),
		"points_earned": total_points_earned,
		"points_spent": total_points_spent,
		"redemptions": redemptions_count
	}

	# Se guardan en local
	var row_data = PackedStringArray([
		Time.get_datetime_string_from_system(),
		snapshot.start,
		snapshot.end,
		str(snapshot.actions),
		str(snapshot.energy),
		str(snapshot.points_earned),
		str(snapshot.points_spent),
		str(snapshot.redemptions)
	])
	_write_csv_log(row_data)
	
	return snapshot

func _send_energy_log():
	# Sin datos no se envian
	if pending_energy <= 0 and total_points_spent <= 0: return

	# se capturan datos
	var data = _capture_log_snapshot()

	# Se prepara el payload
	var payload = {
		"player_id": ManagerSession.user_data.get("id_players", -1),
		"videogame_id": config.ID_GAME,
		"session_start": data.start,
		"session_end": data.end,
		"mod_version": str(config.VERSION),
		"total_points_earned": data.points_earned,
		"total_points_spent": data.points_spent,
		"redemptions_count": data.redemptions,
		"raw_log": {
			"events": [{"type": "game_metrics", "timestamp": data.start, "data": data}],
			"summary": {"total_energy_used": data.energy, "total_actions": data.actions}
		}
	}

	# Se envia al servidor
	var http_request = ManagerApi.api_core.post_game_log(payload, ManagerSession.get_token())
	
	# revisar respuesta del servidor
	var response = await http_request.request_completed
	var response_code = response[1] # Se revisa el código

	# Se válida el resultado para saber si resetear o no
	if response_code == 201:
		print("¡Éxito! Limpiando memoria...")
		_clear_pending_data()
	else:
		print("Error al enviar (%s). Datos mantenidos en memoria para reintento." % response_code)

func _clear_pending_data():
	pending_energy = 0
	pending_actions = 0
	batch_start_energy = 0.0 # Importante resetear esto también
	batch_start_time = ""
	last_event_time = ""
	# Reseteamos métricas de sesión tras éxito
	reset_session_metrics()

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

func _setup_minute_timer():
	minute_timer = Timer.new()
	minute_timer.wait_time = 60.0 # 1 minuto
	minute_timer.autostart = true
	minute_timer.timeout.connect(_on_minute_timer_timeout)
	add_child(minute_timer)

func _on_minute_timer_timeout():
	# Si el jugador está logueado y dentro del bucle del juego, intentamos enviar
	if ManagerSession.is_logged_in and ManagerSession.is_running:
		print("Timer de 1 minuto: Verificando si hay logs pendientes para enviar...")
		_send_energy_log()
