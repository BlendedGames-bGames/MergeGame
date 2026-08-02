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
	_show_toast("No se pudo iniciar sesión. Verifica tu usuario y contraseña.")

'''Método para cerrar sesión'''
func _logout() -> void:
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	print("Cerrando sesión...")
	ManagerSession.logout()
	inputEmail.text = ""
	inputPassword.text = ""

func _show_toast(message: String, duration: float = 2.0) -> void:
	var container = PanelContainer.new()
	container.anchor_left = 0.5
	container.anchor_top = 0.9
	container.grow_horizontal = Control.GROW_DIRECTION_BOTH
	container.grow_vertical = Control.GROW_DIRECTION_BOTH
	container.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(container)

	# Fondo negro semitransparente
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color8(0, 0, 0, 106) # "0000006a"
	stylebox.corner_radius_top_left = 8
	stylebox.corner_radius_top_right = 8
	stylebox.corner_radius_bottom_left = 8
	stylebox.corner_radius_bottom_right = 8
	container.add_theme_stylebox_override("panel", stylebox)

	# Texto blanco
	var toast = Label.new()
	toast.text = message
	toast.add_theme_font_size_override("font_size", 28)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD
	toast.modulate = Color(1,1,1,0) # empieza transparente
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_color", Color.WHITE)
	container.add_child(toast)

	# Animación de aparición y desaparición
	var tween = create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.3) # fade in
	tween.tween_interval(duration)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5) # fade out
	tween.finished.connect(func(): container.queue_free())
