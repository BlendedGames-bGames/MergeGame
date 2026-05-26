extends Control

#señal
signal open_store

# referencias nodos
@onready var logger_lsg = $"."
@onready var panellogin = $PanelContainerLogin
@onready var button_closed_session = %ButtonClosedSession
@onready var button_send = %ButtonOnSesionLSG
@onready var button_canjear : Button = %ButtonCanjear
@onready var user_input = %input_user
@onready var correo_input = %input_correo
@onready var panelprofile = $PanelContainerProfile
@onready var panelstore = %PanelContainerStore
@onready var username = %LabelUserName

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
	
	button_closed_session.pressed.connect(_logout)
	button_send.pressed.connect(_check_credentials)
	
	button_canjear.pressed.connect(_open_store)
	panelstore.go_back.connect(_close_store)
	
	api_auth.login_success.connect(_on_login_success)
	api_auth.login_failed.connect(_on_login_failed)
	api_core.whoami_success.connect(_on_whoami_success)
	api_core.whoami_failed.connect(_on_whoami_failed)
	api_core.points_success.connect(_on_points_success)
	
	puntos = [
		%LabelPointS,%LabelPointF,
		%LabelPointA,%LabelPointC,
		%LabelPointL,%LabelTotalP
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
	ManagerSession.set_token(token)
	panellogin.visible = false
	panelprofile.visible = true
	
func _on_login_failed(error: String) -> void:
	print("Login fallido:", error)
	ManagerSession.set_token("")

func _on_whoami_success(data: Dictionary) -> void:
	print("Token válido, datos del jugador:", data)
	var token = api_auth._load_token_secure()
	ManagerSession.set_token(token)
	username = data["name"]
	api_core.get_points(token, data["id_players"])

func _on_whoami_failed(error: String) -> void:
	print("Token inválido o expirado:", error)
	ManagerSession.set_token("")
	panelprofile.visible = false
	# Forzar mostrar login
	
func _logout() -> void:
	print("Cerrando sesión...")
	Manageruser._flush_energy_log()
	api_auth.clear_token()
	ManagerSession.set_token("")
	username = ""
	user_input.text = ""
	correo_input.text = ""
	panelprofile.visible = false
	panellogin.visible = true

# Se asignan puntos en profile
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

func _open_store():
	panelprofile.visible = false
	panellogin.visible = false
	panelstore.visible = true
	emit_signal("open_store")
	
func _close_store():
	panelstore.visible = false
	panelprofile.visible = true
