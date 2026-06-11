extends Node
# Autoload de ManagerSession
signal app_exit_detected
signal app_paused
signal app_resumed

signal login_success(data)
signal session_invalidated

var is_logged_in: bool = false
var current_token: String = ""
var user_data : Dictionary = {}

var api_core: ApiCore
var api_auth: ApiAuth
var is_running: bool = true
var is_validating := true

func _ready():
	get_tree().auto_accept_quit = false
	
	api_auth = ApiAuth.new()
	add_child(api_auth)
	
	api_core = ApiCore.new()
	add_child(api_core)
	api_core.whoami_success.connect(_on_whoami_success)
	api_core.whoami_failed.connect(_on_whoami_failed)

	# Timer para validar token
	var timer = Timer.new()
	timer.wait_time = 1200 # cada 20 minutos
	timer.autostart = true
	timer.one_shot = false
	add_child(timer)
	timer.timeout.connect(_validate_token)
	
	_load_saved_session()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			print("Aplicación cerrándose")
			is_running = false
			app_exit_detected.emit()
			
			# Limpiar selección de mundo
			config.current_world_res = ""
			config.current_world_dir = ""
			config.current_characters_dir = ""
			config.current_backgrounds_dir = ""
			config.current_items_dir = ""
			config.current_other_dir = ""
			
			get_tree().quit()

		NOTIFICATION_APPLICATION_PAUSED:
			print("Aplicación pausada")
			is_running = false
			app_paused.emit()

		NOTIFICATION_APPLICATION_RESUMED:
			print("Aplicación reanudada")
			is_running = true
			app_resumed.emit()

func logout():
	current_token = ""
	is_logged_in = false
	user_data = {}
	session_invalidated.emit()

func _load_saved_session():
	is_validating = true
	var session = api_auth.load_session_secure()
	var token = session["token"]
	if token == "":
		is_validating = false
		return
	current_token = token
	_validate_token()

func set_token(token: String):
	current_token = token
	is_logged_in = token != ""

	if is_logged_in:
		_validate_token()

func get_token():
	return current_token

func _validate_token():
	if current_token != "":
		api_core.whoami(current_token)

func _on_whoami_success(data: Dictionary):
	is_logged_in = true
	is_validating = false
	user_data = data
	login_success.emit(data)

func _on_whoami_failed(error: String):
	print("Sesión inválida: ", error)
	is_logged_in = false
	is_validating = false
	current_token = ""
	session_invalidated.emit()
