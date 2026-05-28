extends Node
class_name ApiAuth

@onready var http_request: HTTPRequest 

signal login_success(token: String)
signal login_failed(error: String)

func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_request_completed)

func login(username: String, password: String) -> void:
	var url = "https://lsg.diinf.usach.cl/lsg-auth/login"
	var headers = ["Content-Type: application/x-www-form-urlencoded"]
	var body = "grant_type=password&username=%s&password=%s" % [username, password]
	var err = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		emit_signal("login_failed", "Error al enviar request: %s" % err)
		
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data and data.has("access_token"):
			var token = data["access_token"]
			emit_signal("login_success", token)
		else:
			emit_signal("login_failed", "Respuesta sin access_token")
	else:
		emit_signal("login_failed", "Código HTTP: %s" % response_code)

func save_session_secure(token: String, player_id : int) -> void:
	var config = ConfigFile.new()
	config.set_value("auth", "token", token)
	config.set_value("auth", "player_id", player_id)
	config.save_encrypted_pass("user://auth.cfg", "clave_secreta_segura")

func load_session_secure() -> Dictionary:
	var config = ConfigFile.new()
	var err = config.load_encrypted_pass("user://auth.cfg", "clave_secreta_segura")
	if err == OK:
		return {
			"token": config.get_value("auth", "token", ""),
			"player_id": config.get_value("auth", "player_id", -1)
		}
	return {"token": "", "player_id": -1}

func clear_session() -> void:
	var config = ConfigFile.new()
	config.set_value("auth", "token", "")
	config.set_value("auth", "player_id", -1)
	var err = config.save_encrypted_pass("user://auth.cfg","clave_secreta_segura")
	if err != OK:
		push_error("Error al limpiar sesión: %s" % err)
