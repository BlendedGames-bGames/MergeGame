extends Node
# Autoload de Manager Session

# =========================
# Señales de aplicación
# =========================

signal app_exit_detected
signal app_paused
signal app_resumed

# =========================
# Señales de sesión
# =========================

signal open_profile(data: Dictionary, token: String)
signal session_invalidated
signal session_validation_finished(valid: bool)
signal session_check_failed(message: String)

signal logout_requested
signal quit_requested
signal login_start_session

# =========================
# Estado de sesión
# =========================

var is_logged_in: bool = false
var current_token: String = ""
var user_data: Dictionary = {}

var is_running: bool = true

# Solo representa la validación inicial de la credencial guardada.
var is_validating: bool = false

# Evita varias verificaciones simultáneas.
var _remaining_request_in_flight: bool = false
var _remaining_request_is_initial: bool = false
var _token_being_checked: String = ""


func _ready() -> void:
	get_tree().auto_accept_quit = false

	# Conectar señales de ApiAuth.
	ManagerApi.api_auth.remaining_success.connect(_on_remaining_success)
	ManagerApi.api_auth.remaining_failed.connect(_on_remaining_failed)
	ManagerApi.api_auth.refresh_success.connect(_on_refresh_success)
	ManagerApi.api_auth.refresh_failed.connect(_on_refresh_failed)

	# Timer para comprobar la sesión cada 20 minutos.
	var timer := Timer.new()
	timer.wait_time = 1200.0
	timer.autostart = true
	timer.one_shot = false
	timer.timeout.connect(_check_remaining)

	add_child(timer)

	# Se ejecuta de manera diferida para permitir que los autoloads
	# terminen de inicializarse.
	call_deferred("_load_saved_session")

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			print("Aplicación cerrándose")
			# Limpiar selección de mundo
			global.current_world_res = ""
			global.current_world_dir = ""
			global.current_characters_dir = ""
			global.current_backgrounds_dir = ""
			global.current_items_dir = ""
			global.current_other_dir = ""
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

func logout() -> void:
	if not is_logged_in and current_token.is_empty():
		return
	logout_requested.emit()


func finalize_logout() -> void:
	if is_validating:
		_finish_initial_validation(false)
	_invalidate_session(true)


'''Método para tratar de recuperar una sesión una vez entrado al juego'''
func _load_saved_session() -> void:
	is_validating = true

	var session: Dictionary = ManagerApi.api_auth.load_session_secure()

	var token := String(session.get("token", "")).strip_edges()
	var player_id := int(session.get("player_id", -1))
	var player_name := String(session.get("name", ""))

	# No hay una credencial guardada.
	if token.is_empty():
		_finish_initial_validation(false)
		return

	# La credencial guardada está incompleta o dañada.
	if player_id < 0:
		push_warning("La sesión guardada no contiene un jugador válido")
		_clear_saved_session()
		_finish_initial_validation(false)
		return

	current_token = token
	user_data = {
		"id_players": player_id,
		"name": player_name
	}

	_request_remaining_validation(true)
	
func _check_remaining() -> void:
	_request_remaining_validation(false)

func _clear_saved_session() -> void:
	if ManagerApi.api_auth.has_method("clear_session"):
		ManagerApi.api_auth.clear_session()
	else:
		push_warning(
			"ApiAuth no implementa clear_session_secure()"
		)

func _request_remaining_validation(initial_validation: bool) -> void:
	if current_token.is_empty():
		if initial_validation:
			_finish_initial_validation(false)
		return

	if _remaining_request_in_flight:
		return

	_remaining_request_in_flight = true
	_remaining_request_is_initial = initial_validation
	_token_being_checked = current_token

	ManagerApi.api_auth.remaining_token(current_token)

func get_token():
	return current_token

'''Método que recibe si el token sigue valido'''
func _on_remaining_success(valid_token: bool) -> void:
	var was_initial_validation := _remaining_request_is_initial
	var checked_token := _token_being_checked

	_reset_remaining_request()

	# Ignorar una respuesta antigua si el usuario inició o cerró
	# otra sesión mientras la petición estaba en curso.
	if checked_token != current_token:
		if was_initial_validation:
			_finish_initial_validation(is_logged_in)
		return
	if valid_token:
		_start_authenticated_session()
		if was_initial_validation:
			_finish_initial_validation(true)
		print("Token aún válido")
		return
	print("El token guardado ya no es válido")
	_invalidate_session(true)
	if was_initial_validation:
		_finish_initial_validation(false)

func _on_remaining_failed(error) -> void:
	var was_initial_validation := _remaining_request_is_initial
	_reset_remaining_request()
	print("No se pudo verificar la sesión: ", error)
	if was_initial_validation:
		# Limpia token y usuario en memoria, pero no borra
		# la credencial persistente.
		_invalidate_session(false)
		_finish_initial_validation(false)

	session_check_failed.emit(
		"No se pudo comprobar la sesión guardada"
	)

'''Método que actualiza cuando el token se refresca'''
func _on_refresh_success(success: bool) -> void:
	if not success:
		_on_refresh_failed(false)
		return
	var session: Dictionary = (
		ManagerApi.api_auth.load_session_secure()
	)
	var refreshed_token := String(
		session.get("token", "")
	).strip_edges()
	var player_id := int(session.get("player_id", -1))
	var player_name := String(session.get("name", ""))
	if refreshed_token.is_empty() or player_id < 0:
		push_warning("La sesión renovada contiene datos inválidos")
		finalize_logout()
		return
	current_token = refreshed_token
	user_data = {
		"id_players": player_id,
		"name": player_name
	}
	_start_authenticated_session()
	if is_validating:
		_finish_initial_validation(true)
	print("Token refrescado correctamente")

func _finish_initial_validation(valid: bool) -> void:
	if not is_validating:
		return

	is_validating = false
	session_validation_finished.emit(valid)
	
func _on_refresh_failed(bandera: bool):
	print("Error al refrescar token")
	finalize_logout()

func _start_authenticated_session(
	force_open_profile: bool = false
) -> void:
	var was_logged_in := is_logged_in

	is_logged_in = true

	if not was_logged_in:
		login_start_session.emit(user_data)

	if not was_logged_in or force_open_profile:
		open_profile.emit(user_data, current_token)

func _reset_remaining_request() -> void:
	_remaining_request_in_flight = false
	_remaining_request_is_initial = false
	_token_being_checked = ""

func _invalidate_session(clear_saved_session: bool) -> void:
	var had_session := (
		is_logged_in
		or not current_token.is_empty()
		or not user_data.is_empty()
	)
	is_logged_in = false
	current_token = ""
	user_data.clear()
	_reset_remaining_request()
	if clear_saved_session:
		_clear_saved_session()
	if had_session:
		session_invalidated.emit()

func set_token(
	token: String,
	data_player: Dictionary = {}
) -> void:
	var clean_token := token.strip_edges()

	if clean_token.is_empty():
		_invalidate_session(false)
		return

	current_token = clean_token
	user_data = data_player.duplicate(true)
	_reset_remaining_request()

	if is_validating:
		_finish_initial_validation(true)
	_start_authenticated_session(true)
	#print("user_data login/refresh: ", user_data)
