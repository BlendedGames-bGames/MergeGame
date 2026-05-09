extends Control

#señal
signal closed_perfil_lsg()

# referencias nodos
@onready var logger_lsg = $"."
@onready var button_closed_session = $PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/ButtonClosedSession
@onready var button_send = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/ButtonOnSesionLSG
@onready var button_closed : Button = $PanelContainerLogin/VBoxContainer/MarginContainer2/HBoxContainer/ButtonClosed
@onready var user_input = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/input_user
@onready var correo_input = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/input_correo
@onready var panelprofile = $PanelContainerProfile
@onready var username = $PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/VBoxContainer/LabelUserName

var api_auth: ApiAuth
var api_core: ApiCore

var puntos_afectivo = 0
var puntos_fisico = 0
var puntos_linguistico = 0
var puntos_mental = 0
var puntos_social = 0

var puntos = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	api_auth = ApiAuth.new()
	add_child(api_auth)
	api_core = ApiCore.new()
	add_child(api_core)
	button_closed.pressed.connect(_closed_perfil_lsg)
	button_closed_session.pressed.connect(_logout)
	button_send.pressed.connect(_check_credentials)
	api_auth.login_success.connect(_on_login_success)
	api_auth.login_failed.connect(_on_login_failed)
	api_core.whoami_success.connect(_on_whoami_success)
	api_core.whoami_failed.connect(_on_whoami_failed)
	api_core.points_success.connect(_on_points_success)
	
	puntos = [
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/GridContainer/LabelPointS,
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/GridContainer/LabelPointF,
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/GridContainer/LabelPointA,
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/GridContainer/LabelPointC,
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/GridContainer/LabelPointL,
		$PanelContainerProfile/VBoxContainer/MarginContainer/VBoxContainer2/LabelTotalP
	]
	
	user_input.secret = true # hacer secreta esa entrada
	
	# Al iniciar, intenta cargar token guardado
	load_login()
	
	
func load_login():
	print("Entrando a load_login")
	var token = api_auth._load_token_secure()
	if token != "":
		print("Probar entrar con: ", token)
		# Valida el token contra whoami
		api_core.whoami(token)
	else:
		print("No hay token")
		# No hay token guardado, muestra login
		panelprofile.visible = false

func _check_credentials() -> void:
	var password = user_input.text
	var username = correo_input.text
	
	print("password: " + password)
	print("username: " + username)
	
	user_input.text = ""
	correo_input.text = ""
	
	api_auth.login(username, password)

		

func _on_login_success(token: String) -> void:
	print("Token recibido:", token)
	api_core.whoami(token)
	
	api_auth.save_token_secure(token)
	panelprofile.visible = true
	
func _on_login_failed(error: String) -> void:
	print("Login fallido:", error)

func _on_whoami_success(data: Dictionary) -> void:
	print("Token válido, datos del jugador:", data)
	var token = api_auth._load_token_secure()
	username.text = data["name"]
	api_core.get_points(token, data["id_players"])


func _on_whoami_failed(error: String) -> void:
	print("Token inválido o expirado:", error)
	panelprofile.visible = false
	# Forzar mostrar login
	
func _logout() -> void:
	print("Cerrando sesión...")
	api_auth.clear_token()
	panelprofile.visible = false
	# Aquí puedes mostrar el panel de login si lo tienes separado
	# Por ejemplo: $PanelContainerLogin.visible = true

	
func _on_points_success(data: Array) -> void:
	for attr in data:
		match attr["attribute_name"]:
			"Afectivo":
				puntos_afectivo = attr["snapshot_points"]
			"Fisico":
				puntos_fisico = attr["snapshot_points"]
			"Linguistico":
				puntos_linguistico = attr["snapshot_points"]
			"Mental":
				puntos_mental = attr["snapshot_points"]
			"Social":
				puntos_social = attr["snapshot_points"]
		
	puntos[0].text = str(puntos_social)
	puntos[1].text = str(puntos_fisico)
	puntos[2].text = str(puntos_afectivo)
	puntos[3].text = str(puntos_mental)
	puntos[4].text = str(puntos_linguistico)
	set_total_puntos()
	panelprofile.visible = true
	
func set_total_puntos():
	var total_puntos = puntos_afectivo + puntos_fisico + puntos_linguistico + puntos_mental + puntos_social
	puntos[5].text = "Total puntos: " + str(total_puntos)

'''Método que manda la señal para el perfil'''
func _closed_perfil_lsg():
	username = ""
	user_input.text = ""
	correo_input.text = ""
	emit_signal("closed_perfil_lsg")
	panelprofile.visible = false
