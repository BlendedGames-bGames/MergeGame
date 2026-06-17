extends Node
# Autoload de ManagerSession
signal app_exit_detected
signal app_paused
signal app_resumed

signal open_profile(data : Dictionary, token: String)
signal session_invalidated
signal logout_requested
signal quit_requested
signal login_start_session

var is_logged_in: bool = false
var current_token: String = ""
var user_data : Dictionary = {}

var is_running: bool = true
var is_validating := true

func _ready():
	get_tree().auto_accept_quit = false
	
	# Timer para validar token
	var timer = Timer.new()
	timer.wait_time = 1200 # cada 20 minutos
	timer.autostart = true
	timer.one_shot = false
	add_child(timer)
	timer.timeout.connect(_check_remaining)
	
	# Conectar señales de ApiAuth
	ManagerApi.api_auth.remaining_success.connect(_on_remaining_success)
	ManagerApi.api_auth.remaining_failed.connect(_on_remaining_failed)
	ManagerApi.api_auth.refresh_success.connect(_on_refresh_success)
	ManagerApi.api_auth.refresh_failed.connect(_on_refresh_failed)
	
	_load_saved_session()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			print("Aplicación cerrándose")
			# Limpiar selección de mundo
			config.current_world_res = ""
			config.current_world_dir = ""
			config.current_characters_dir = ""
			config.current_backgrounds_dir = ""
			config.current_items_dir = ""
			config.current_other_dir = ""
			quit_requested.emit()
			is_running = false
			app_exit_detected.emit()

		NOTIFICATION_APPLICATION_PAUSED:
			print("Aplicación pausada")
			is_running = false
			app_paused.emit()

		NOTIFICATION_APPLICATION_RESUMED:
			print("Aplicación reanudada")
			is_running = true
			app_resumed.emit()

func logout():
	emit_signal("logout_requested")

func finalize_logout():
	current_token = ""
	is_logged_in = false
	user_data = {}
	emit_signal("session_invalidated")

'''Método para tratar de recuperar una sesión una vez entrado al juego'''
func _load_saved_session():
	is_validating = true
	var session = ManagerApi.api_auth.load_session_secure()
	var token = session["token"]
	if token == "":
		is_validating = false
		return
	current_token = token
	user_data = {
		"id_players": session["player_id"],
		"name": session["name"]
	}
	_check_remaining()

func set_token(token: String, data_player: Dictionary = {}):
	current_token = token
	is_logged_in = token != ""
	if is_logged_in:
		user_data = data_player
		print("user_data login/refresh:", user_data)
		ManagerGameSession.state = ManagerGameSession.SessionState.LOGGED_IN
		emit_signal("login_start_session", user_data)
		emit_signal("open_profile", user_data, get_token())
	else:
		finalize_logout()

func get_token():
	return current_token

'''Método que válida si el token sigue válido'''
func _check_remaining():
	if current_token != "":
		ManagerApi.api_auth.remaining_token(current_token)

'''Método que recibe si el token sigue valido'''
func _on_remaining_success(bandera: bool):
	if bandera:
		_start_authenticated_session()
		print("Token aún válido")
	else:
		finalize_logout()

func _on_remaining_failed(bandera: bool):
	print("Error al verificar remaining")

'''Método que actualiza cuando el token se refresca'''
func _on_refresh_success(bandera: bool):
	print("Token refrescado correctamente")
	# Cargar nueva sesión guardada
	var session = ManagerApi.api_auth.load_session_secure()
	current_token = session["token"]
	user_data = {
		"id_players": session["player_id"],
		"name": session["name"]
	}
	is_logged_in = true
	emit_signal("open_profile", user_data, current_token)

func _on_refresh_failed(bandera: bool):
	print("Error al refrescar token")
	finalize_logout()

func _start_authenticated_session():
	is_logged_in = true
	login_start_session.emit(user_data)
	open_profile.emit(user_data, current_token)
