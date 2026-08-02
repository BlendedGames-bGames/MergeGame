extends Node
# Autoload de ManagerGameSession

signal session_closed

var current_session_id: int = -1
var waiting_for_quit: bool = false

enum SessionState {
	LOGGED_OUT,
	LOGGED_IN,
	STARTING,
	ACTIVE,
	ENDING
}

var state: SessionState = SessionState.LOGGED_OUT


func _ready() -> void:
	ManagerApi.api_core.session_success.connect(_on_session_started)
	ManagerApi.api_core.session_end.connect(_on_session_ended)

	ManagerSession.login_start_session.connect(_start_session)
	ManagerSession.logout_requested.connect(_on_logout_requested)
	ManagerSession.quit_requested.connect(_on_quit_requested)
	ManagerSession.session_invalidated.connect(_on_session_invalidated)


# Se ejecuta después de autenticar correctamente al jugador.
func _start_session(data: Dictionary) -> void:
	# Evita crear dos sesiones simultáneas.
	if state in [
		SessionState.STARTING,
		SessionState.ACTIVE,
		SessionState.ENDING
	]:
		return

	var token :String= ManagerSession.get_token()
	var player_id := int(data.get("id_players", -1))

	if token.is_empty():
		push_warning(
			"No se puede iniciar la sesión de juego: token vacío"
		)
		state = SessionState.LOGGED_OUT
		return

	if player_id < 0:
		push_warning(
			"No se puede iniciar la sesión de juego: jugador inválido"
		)
		state = SessionState.LOGGED_OUT
		return

	# ManagerGameSession administra su propio estado.
	state = SessionState.LOGGED_IN
	state = SessionState.STARTING

	print("Solicitando el inicio de una sesión de juego")

	ManagerApi.api_core.start_session(
		token,
		player_id
	)

# Recibe el resultado exitoso del servidor.
func _on_session_started(data: Dictionary) -> void:
	if state != SessionState.STARTING:
		return
	var session_id := int(data.get("id_session", -1))
	if session_id < 0:
		push_warning(
			"El servidor no devolvió un identificador de sesión válido"
		)
		state = SessionState.LOGGED_IN
		return
	current_session_id = session_id
	state = SessionState.ACTIVE
	print("Sesión de juego iniciada: ", current_session_id)

# Cierra la sesión de juego, pero no la autenticación.
func close_session() -> bool:
	if state != SessionState.ACTIVE:
		print("No hay una sesión de juego activa")
		return true

	var token : String = ManagerSession.get_token()
	var player_id := int(
		ManagerSession.user_data.get("id_players", -1)
	)

	if token.is_empty() or player_id < 0:
		push_warning(
			"No se puede solicitar el cierre de la sesión de juego"
		)
		_reset_game_session()
		return false

	state = SessionState.ENDING

	print("Cerrando sesión de juego: ", current_session_id)

	ManagerApi.api_core.end_session(
		token,
		player_id,
		current_session_id
	)

	# Evita esperar indefinidamente si el servidor no responde.
	var elapsed := 0.0
	var timeout := 10.0

	while state == SessionState.ENDING and elapsed < timeout:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1

	if state == SessionState.ENDING:
		push_warning(
			"No se recibió confirmación del cierre de sesión"
		)

		current_session_id = -1
		state = SessionState.LOGGED_IN
		return false

	return true


func _on_session_ended(_data) -> void:
	if state != SessionState.ENDING:
		return
	print("Sesión de juego cerrada correctamente")
	current_session_id = -1
	state = SessionState.LOGGED_IN
	session_closed.emit()


# El usuario pulsó cerrar sesión.
func _on_logout_requested() -> void:
	print("Cierre de sesión solicitado")
	if state == SessionState.STARTING:
		await _wait_for_start_result()
	if state == SessionState.ACTIVE:
		await close_session()
	ManagerSession.finalize_logout()
	_reset_game_session()


func _on_quit_requested() -> void:
	waiting_for_quit = true
	if state == SessionState.STARTING:
		await _wait_for_start_result()
	if state == SessionState.ACTIVE:
		await close_session()
	# No se elimina la credencial guardada.
	get_tree().quit()

# Se ejecuta cuando ManagerSession invalida la autenticación.
func _on_session_invalidated() -> void:
	_reset_game_session()


func _reset_game_session() -> void:
	current_session_id = -1
	state = SessionState.LOGGED_OUT


func _wait_for_start_result(timeout: float = 10.0) -> void:
	var elapsed := 0.0
	while state == SessionState.STARTING and elapsed < timeout:
		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1
	if state == SessionState.STARTING:
		push_warning(
			"No se recibió respuesta al iniciar la sesión de juego"
		)
