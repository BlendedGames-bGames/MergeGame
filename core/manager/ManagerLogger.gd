extends Node
# ManagerLogger

# --- VARIABLES DE SESIÓN 
var total_points_earned : int = 0
var total_points_spent : int = 0
var redemptions_count : int = 0

# --- VARIABLES DE LOGGER 
var pending_energy := 0.0
var pending_actions := 0
var batch_start_energy := 0.0
var batch_start_time := ""
var last_event_time := ""

var current_total_energy := 0.0

var logger_activate: bool = true # indica si el logger esta activado o no

var post_game_log_override: Callable = Callable()

func _ready():
	load_save_data()
	_setup_timer() # así bloqueo el logger

func _setup_timer():
	var timer = Timer.new()
	timer.wait_time = 60.0 # 1 minuto
	timer.autostart = true
	timer.timeout.connect(_send_energy_log)
	add_child(timer)

'''Método para actualizar la energia'''
func log_energy_usage(amount: float, initial_energy: float, current_total: float):
	current_total_energy = current_total
	
	if pending_energy <= 0:
		batch_start_time = _current_iso8601()
		batch_start_energy = initial_energy
	
	pending_energy += amount
	pending_actions += 1
	last_event_time = _current_iso8601()
	update_save_file()

'''Método para actualizar el uso de puntos'''
func log_points(earned: int = 0, spent: int = 0, redemptions: int = 0):
	total_points_earned += earned
	total_points_spent += spent
	redemptions_count += redemptions
	update_save_file()

'''Método para escribir el csv'''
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
				"Puntos_Gastados", 
				"Redenciones"
			])
			file.store_csv_line(headers)
		
		file.store_csv_line(row_data)
		file.close()


'''Método para crear el cuerpo con los datos'''
func _capture_log_snapshot() -> Dictionary:
	var snapshot = {
		"energy": pending_energy,
		"actions": pending_actions,
		"start": batch_start_time if batch_start_time != "" else _current_iso8601(),
		"end": last_event_time if last_event_time != "" else _current_iso8601(),
		"initial_energy": batch_start_energy,
		"final_energy": current_total_energy,
		"points_earned": total_points_earned,
		"points_spent": total_points_spent,
		"redemptions": redemptions_count
	}
	return snapshot

'''Método para enviar datos al servidor y guardar en local'''
func _send_energy_log():
	
	if not ManagerSession.is_logged_in or not ManagerSession.is_running:
		return
	
	if pending_energy <= 0 and total_points_spent <= 0:
		return

	# Formatear en JSON los datos recopilados
	var data = _capture_log_snapshot()

	# Se prepara el payload
	var payload = {
		"player_id": ManagerSession.user_data.get("id_players", -1),
		"videogame_id": global.ID_GAME,
		"session_start": data.start,
		"session_end": data.end,
		"mod_version": str(global.VERSION),
		"total_points_earned": data.points_earned,
		"total_points_spent": data.points_spent,
		"redemptions_count": data.redemptions,
		"raw_log": {
			"events": [{"type": "game_metrics", "timestamp": data.start, "data": data}],
			"summary": {"total_energy_used": data.energy, "total_actions": data.actions}
		}
	}

	# Se envia al servidor
	var http_request

	if post_game_log_override.is_valid():
		http_request = post_game_log_override.call(
			payload,
			ManagerSession.get_token()
		)
	else:
		http_request = ManagerApi.api_core.post_game_log(
			payload,
			ManagerSession.get_token()
		)
	
	# revisar respuesta del servidor
	var response = await http_request.request_completed
	var response_code = response[1] # Se revisa el código

	# Se válida el resultado para saber si resetear o no
	if response_code == 201:
		print("¡Éxito! Limpiando memoria...")
		# escribir en CSV solo si fue exitoso
		var row_data = PackedStringArray([
			Time.get_datetime_string_from_system(),
			data.start,
			data.end,
			str(data.actions),
			str(data.energy),
			str(data.points_spent),
			str(data.redemptions)
		])
		await _write_csv_log(row_data)
		_clear_pending_data()
	else:
		print("Error al enviar (%s). Datos mantenidos en memoria para reintento." % response_code)

func _clear_pending_data():
	pending_energy = 0
	pending_actions = 0
	batch_start_energy = 0.0
	batch_start_time = ""
	total_points_earned = 0
	total_points_spent = 0
	redemptions_count = 0
	# Reseteamos métricas de sesión tras éxito
	reset_session_metrics()
	
	update_save_file() # también en el save se actualiza
	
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

# --- MÉTODOS DE SAVE ENCRIPTADO ---
func load_save_data():
	var file_path = "user://save_logger.cfg"
	var config = ConfigFile.new()
	var err = config.load_encrypted_pass(file_path, global.ENCRYPTION_KEY)
	
	if err != OK:
		print("No se encontró archivo de logs previo, iniciando sesión limpia.")
		return
	
	pending_energy = config.get_value("logger", "pending_energy", 0.0)
	pending_actions = config.get_value("logger", "pending_actions", 0)
	batch_start_energy = config.get_value("logger", "batch_start_energy", 0.0)
	batch_start_time = config.get_value("logger", "batch_start_time", "")
	
	total_points_earned = config.get_value("logger", "total_points_earned", 0)
	total_points_spent = config.get_value("logger", "total_points_spent", 0)
	redemptions_count = config.get_value("logger", "redemptions_count", 0)
	
	print("Datos del logger recuperados con éxito.")

func update_save_file():
	var file_path = "user://save_logger.cfg"
	var config = ConfigFile.new()
	
	config.set_value("logger", "pending_energy", pending_energy)
	config.set_value("logger", "pending_actions", pending_actions)
	config.set_value("logger", "batch_start_energy", batch_start_energy)
	config.set_value("logger", "batch_start_time", batch_start_time)
	config.set_value("logger", "total_points_earned", total_points_earned)
	config.set_value("logger", "total_points_spent", total_points_spent)
	config.set_value("logger", "redemptions_count", redemptions_count)
	
	var err = config.save_encrypted_pass(file_path, global.ENCRYPTION_KEY)
	if err != OK:
		push_error("Error al guardar logger: %s" % str(err))
