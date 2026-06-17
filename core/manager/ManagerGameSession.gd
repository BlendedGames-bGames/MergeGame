extends Node
# Autoload de ManagerGameSession

signal session_closed

var current_session_id := -1
var waiting_for_quit := false
enum SessionState {LOGGED_OUT, LOGGED_IN, STARTING, ACTIVE, ENDING}

var state = SessionState.LOGGED_OUT

func _ready():
	ManagerApi.api_core.session_success.connect(_on_session_started)
	ManagerApi.api_core.session_end.connect(_on_session_ended)

	ManagerSession.login_start_session.connect(_start_session) # cuando se logea se inicia sesión
	
	ManagerSession.logout_requested.connect(_on_logout_requested)
	ManagerSession.quit_requested.connect(_on_quit_requested)
	
	
'''Método que se inicia cuando detecta el login exitoso, automaticamente se crea una sesión'''
func _start_session(data):
	if state != SessionState.LOGGED_IN:
		return

	state = SessionState.STARTING
	var token = ManagerSession.get_token()
	if token == "":
		return

	print("Enviando para obtener el inicio de sesión")
	ManagerApi.api_core.start_session(token,data["id_players"])
	
'''Método que recibe el inicio de una sessión de juego exitoso'''
func _on_session_started(data):
	print("Llega un inicio de sesión")
	current_session_id = data["id_session"]
	state = SessionState.ACTIVE
	print("Sesión nueva en id_session: ", data["id_session"])
	
'''Método que se inicia cuando se cierra sesión'''
func close_session():
	print("Intentando cerrar sesión de juego")
	print("Token:", ManagerSession.get_token())
	print("Session ID:", current_session_id)

	if state != SessionState.ACTIVE:
		print("No hay sesión activa")
		return

	state = SessionState.ENDING

	ManagerApi.api_core.end_session(
		ManagerSession.get_token(),
		ManagerSession.user_data["id_players"],
		current_session_id
	)

	await session_closed
	
	
'''Método que recibe una salida de sesión del servidor exitosa'''
func _on_logout_requested():
	print("A _on_logout_requested")
	await Manageruser._send_energy_log()
	await close_session()
	ManagerApi.api_auth.clear_session()
	ManagerSession.finalize_logout()

func _on_quit_requested():
	waiting_for_quit = true
	if state == SessionState.ACTIVE:
		await _on_logout_requested()
	else:
		get_tree().quit()
		
'''Método para setear sessión como nula'''
func _on_session_ended(data):
	print("Sesión cerrada correctamente")
	current_session_id = -1
	session_closed.emit()
