extends Control
class_name LoggerLSG

#señal
signal open_store
signal logout_requested

# referencias nodos
@onready var panellogin = %PanelContainerLogin
@onready var panelprofile = %PanelContainerProfile
@onready var panelstore = %PanelContainerStore

@onready var button_closed_session = %ButtonClosedSession
@onready var button_canjear : Button = %ButtonCanjear

@onready var btn_closed_modal_lsg : Button = %ButtonClosedModalLSG

func _ready() -> void:
	button_closed_session.pressed.connect(panellogin._logout)
	panelstore.item_redeemed.connect(panelprofile._on_item_redeemed)
	button_canjear.pressed.connect(_open_store)
	panelstore.go_back.connect(_close_store)
	
	ManagerSession.open_profile.connect(_open_profile)
	ManagerApi.api_core.points_success.connect(panelprofile._on_points_success)
	ManagerSession.session_invalidated.connect(_on_session_lost)
	
	panelprofile.visible = false
	panelstore.visible = false
	
	btn_closed_modal_lsg.pressed.connect(_close_modal_lsg)

	_refresh_ui()
	
	# revisa si se tiene sesión previa para ir directo al profile
	if ManagerSession.is_logged_in and !ManagerSession.user_data.is_empty():
		_open_profile(ManagerSession.user_data, ManagerSession.get_token())
	
func _refresh_ui():
	if ManagerSession.is_validating:
		panellogin.visible = false
		panelprofile.visible = false
		return
	panelprofile.visible = ManagerSession.is_logged_in
	panellogin.visible = !ManagerSession.is_logged_in
	
func _on_session_lost():
	print("Sesión perdida")
	_close_profile()

'''Método que redirige a profile y manda para actualizar'''
func _open_profile(data: Dictionary, token: String):
	if token != "":
		panellogin.visible = false
		panelprofile.visible = true
		panelstore.visible = false
		panelprofile._on_profile_ready(data, token)
	print("Dirigiendo a profile")
	
func _close_profile():
	panellogin.visible = true
	panelprofile.visible = false
	panelstore.visible = false
	print("Dirigiendo a login")
	
func _open_store():
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	panelprofile.visible = false
	panellogin.visible = false
	panelstore.visible = true
	emit_signal("open_store")
	print("Dirigiendo a store")
	
func _close_store():
	panelstore.visible = false
	panelprofile.visible = true
	print("Cerrando store")

func _close_modal_lsg():
	self.visible = false
