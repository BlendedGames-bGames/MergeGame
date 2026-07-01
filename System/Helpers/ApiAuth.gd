extends Node
class_name ApiAuth

@onready var http_request: HTTPRequest = HTTPRequest.new()
@onready var req_token_remaining : HTTPRequest = HTTPRequest.new()
@onready var req_token_refresh : HTTPRequest = HTTPRequest.new()

signal login_success(data: Dictionary, data_player: Dictionary)
signal login_failed(error: String)
signal remaining_success(bandera: bool)
signal remaining_failed(bandera: bool)
signal refresh_success(bandera : bool)
signal refresh_failed(bandera: bool)

var rute_auth: String = "https://modulonarrativa.onrender.com/auth"

func _ready() -> void:
	add_child(http_request)
	add_child(req_token_remaining)
	add_child(req_token_refresh)
	http_request.request_completed.connect(_on_request_completed)
	req_token_remaining.request_completed.connect(_on_remaining_token)
	req_token_refresh.request_completed.connect(_on_refresh_token)

'''Método para iniciar sesión'''
func login(username: String, password: String) -> void:
	var url = rute_auth + "/login"
	var headers = ["Content-Type: application/x-www-form-urlencoded"]
	var body = "grant_type=password&username=%s&password=%s" % [username, password]
	var err = http_request.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		emit_signal("login_failed", "Error al enviar request: %s" % err)
		
'''Método para verificar cuanto le falta al token para que venza'''
func remaining_token(token : String):
	var url = rute_auth + "/token/remaining"
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_token_remaining.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("remaining_failed", "Error al enviar request: %s" % err)
		
'''Método para refrescar token'''
func refresh_token(token : String):
	var url = rute_auth + "/token/refresh"
	var headers = ["Authorization: Bearer %s" % token]
	var err = req_token_refresh.request(url, headers, HTTPClient.METHOD_POST)
	if err != OK:
		emit_signal("refresh_failed", "Error al enviar request: %s" % err)

'''Método que recibe respuesta del inicio de sesión'''
func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data and data.has("access_token"):
			var data_player = {}
			if data.has("player"):
				data_player = data["player"]
			var data_no_player = data.duplicate()
			data_no_player.erase("player")
			emit_signal("login_success", data_no_player, data_player)
		else:
			emit_signal("login_failed", "Respuesta sin access_token")
	else:
		emit_signal("login_failed", "Código HTTP: %s" % response_code)

'''Método que recibe la respuesta de remaining'''
func _on_remaining_token(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data and data.has("expires_in_seconds"):
			var segundos = int(data["expires_in_seconds"])
			var bandera = segundos > 0
			emit_signal("remaining_success", bandera)

			# Umbral de seguridad: si quedan menos de 300 segundos (~5 min), refrescar
			if segundos < 300:
				print("Token cerca de expirar, refrescando automáticamente…")
				var token = load_session_secure()["token"]
				if token != "":
					refresh_token(token)
		else:
			emit_signal("remaining_failed", false)
	else:
		emit_signal("remaining_failed", false)

'''Método que recibe la respuesta de refresh'''
func _on_refresh_token(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data and data.has("access_token"):
			# Extraer datos del player
			var player_id = -1
			var name = ""
			if data.has("player"):
				var player = data["player"]
				player_id = player.get("id_players", -1)
				name = player.get("name", "")

			# Guardar todo en sesión segura
			save_session_secure(data["access_token"], player_id, name)
			emit_signal("refresh_success", true)

			# Log opcional
			print("Nuevo token guardado, expira en: %s segundos" % data["expires_in_seconds"])
			print("Expira en fecha: %s" % data["expires_at"])
			print("Player: %s (%s)" % [name, player_id])
		else:
			emit_signal("refresh_failed", false)
	else:
		emit_signal("refresh_failed", false)

'''Método que guarda la información de token y player_id'''
func save_session_secure(token: String, player_id: int, name: String) -> void:
	var config = ConfigFile.new()
	config.set_value("auth", "token", token)
	config.set_value("auth", "player_id", player_id)
	config.set_value("auth", "name", name)	
	config.save_encrypted_pass("user://auth.cfg", "clave_secreta_segura")

'''Método que trae la información guardada en save'''
func load_session_secure() -> Dictionary:
	var config = ConfigFile.new()
	var err = config.load_encrypted_pass("user://auth.cfg", "clave_secreta_segura")
	if err == OK:
		return {
			"token": config.get_value("auth", "token", ""),
			"player_id": config.get_value("auth", "player_id", -1),
			"name": config.get_value("auth", "name", "")
		}
	return {"token": "", "player_id": -1}

'''Método que limpia el archivo'''
func clear_session() -> void:
	var config = ConfigFile.new()
	config.set_value("auth", "token", "")
	config.set_value("auth", "player_id", -1)
	config.set_value("auth", "name", "")
	var err = config.save_encrypted_pass("user://auth.cfg","clave_secreta_segura")
	if err != OK:
		push_error("Error al limpiar sesión: %s" % err)
