extends Node
# Autoload de ManagerSession
signal app_exit_detected
signal app_paused
signal app_resumed

var is_logged_in: bool = false
var current_token: String = ""
var api_core: ApiCore
var is_running: bool = true

func _ready():
	api_core = ApiCore.new()
	add_child(api_core)
	api_core.whoami_success.connect(_on_whoami_success)
	api_core.whoami_failed.connect(_on_whoami_failed)

	# Timer para validar cada 30 minutos
	var timer = Timer.new()
	timer.wait_time = 1800 # 30 minutos
	timer.autostart = true
	timer.one_shot = false
	add_child(timer)
	timer.timeout.connect(_validate_token)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			is_running = false
			emit_signal("app_exit_detected")
		NOTIFICATION_APPLICATION_PAUSED:
			is_running = false
			emit_signal("app_paused")
		NOTIFICATION_APPLICATION_RESUMED:
			is_running = true
			emit_signal("app_resumed")

func set_token(token: String):
	current_token = token
	is_logged_in = true
	_validate_token() # valida inmediatamente

func _validate_token():
	if current_token != "":
		api_core.whoami(current_token)

func _on_whoami_success(data: Dictionary):
	is_logged_in = true

func _on_whoami_failed(error: String):
	is_logged_in = false
