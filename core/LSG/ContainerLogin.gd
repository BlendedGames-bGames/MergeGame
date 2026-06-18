extends PanelContainer
class_name ContainerLogin

@onready var inputEmail : LineEdit = %input_correo
@onready var inputPassword : LineEdit = %input_user
@onready var btnStartLogin : Button = %ButtonOnSesionLSG

func _ready() -> void:
	ManagerApi.api_auth.login_success.connect(_on_login_success)
	ManagerApi.api_auth.login_failed.connect(_on_login_failed)

	inputPassword.secret = true # hacer secreta esa entrada
	btnStartLogin.pressed.connect(_start_login)

'''Método para iniciar sesión'''
func _start_login() -> void:
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	var password = inputPassword.text
	var username = inputEmail.text
	ManagerApi.api_auth.login(username, password)

'''Método cuando la sesión al servidor fue un exito'''
func _on_login_success(data_no_player: Dictionary, data_player: Dictionary) -> void:
	var token = data_no_player.get("access_token", "")
	if token == "":
		print("Login sin token válido")
		return

	print("Token recibido:", token)
	inputEmail.text = ""
	inputPassword.text = ""

	# Guardar sesión segura con token y datos del player
	var player_id = data_player.get("id_players", -1)
	var name = data_player.get("name", "")
	ManagerApi.api_auth.save_session_secure(token, player_id, name)

	# Pasar token y datos al ManagerSession
	ManagerSession.set_token(token, data_player)
	
'''Método cuando la sesión al servidor fallo'''
func _on_login_failed(error: String) -> void:
	print("Login fallido:", error)
	ManagerSession.set_token("")

'''Método para cerrar sesión'''
func _logout() -> void:
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	print("Cerrando sesión...")
	ManagerSession.logout()
	inputEmail.text = ""
	inputPassword.text = ""
