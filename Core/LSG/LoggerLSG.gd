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

func _ready() -> void:
	api_auth = ApiAuth.new()
	add_child(api_auth)
	api_core = ApiCore.new()
	add_child(api_core)
	
	button_closed_session.pressed.connect(_logout)
	button_send.pressed.connect(_check_credentials)
	
	panelstore.item_redeemed.connect(_on_item_redeemed)
	button_canjear.pressed.connect(_open_store)
	panelstore.go_back.connect(_close_store)
	
	api_auth.login_success.connect(_on_login_success)
	api_auth.login_failed.connect(_on_login_failed)
	api_core.points_success.connect(_on_points_success)
	
	puntos = [%LabelPointS,%LabelPointF,%LabelPointA,%LabelPointC,%LabelPointL,%LabelTotalP]
	user_input.secret = true # hacer secreta esa entrada
	# Al iniciar, intenta cargar token guardado
	ManagerSession.login_success.connect(_on_session_ready)
	ManagerSession.session_invalidated.connect(_on_session_lost)
	
	panelprofile.visible = false
	panellogin.visible = false

	_refresh_ui()
	
	# revisa si se tiene sesión previa
	if ManagerSession.is_logged_in and !ManagerSession.user_data.is_empty():
		_on_session_ready(ManagerSession.user_data)
	
func _check_credentials() -> void:
	var password = user_input.text
	var username = correo_input.text
	print("password: " + password)
	print("username: " + username)
	api_auth.login(username, password)
	
func _refresh_ui():
	if ManagerSession.is_validating:
		panellogin.visible = false
		panelprofile.visible = false
		return
	panelprofile.visible = ManagerSession.is_logged_in
	panellogin.visible = !ManagerSession.is_logged_in

func _on_login_success(token: String) -> void:
	print("Token recibido:", token)
	user_input.text = ""
	correo_input.text = ""
	ManagerSession.set_token(token)
	
func _on_login_failed(error: String) -> void:
	print("Login fallido:", error)
	ManagerSession.set_token("")

func _on_session_ready(data: Dictionary):
	print("Sesión restaurada")
	username.text = data["name"]
	panelprofile.visible = true
	panellogin.visible = false
	var token = ManagerSession.get_token()
	var player_id = data["id_players"]
	api_auth.save_session_secure(token, player_id)
	api_core.get_points(token, player_id)
	
func _on_session_lost():
	print("Sesión perdida")
	username.text = ""
	panelprofile.visible = false
	panellogin.visible = true
	
func _logout() -> void:
	print("Cerrando sesión...")
	Manageruser._flush_energy_log()
	api_auth.clear_session()
	ManagerSession.logout()
	user_input.text = ""
	correo_input.text = ""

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
	panelprofile.visible = true

'''Método para refrescar los puntos de profile'''
func _on_item_redeemed():
	var token = ManagerSession.get_token()
	var player_id = ManagerSession.user_data["id_players"]
	api_core.get_points(token, player_id) # refresca puntos

func _open_store():
	panelprofile.visible = false
	panellogin.visible = false
	panelstore.visible = true
	emit_signal("open_store")
	
func _close_store():
	panelstore.visible = false
	panelprofile.visible = true
