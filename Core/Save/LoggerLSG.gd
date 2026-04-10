extends Control

#señal
signal closed_perfil_lsg()

# referencias nodos
@onready var logger_lsg = $"."
@onready var button_send = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/ButtonOnSesionLSG
@onready var button_closed : Button = $PanelContainerLogin/VBoxContainer/MarginContainer2/HBoxContainer/ButtonClosed
@onready var user_input = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/input_user
@onready var correo_input = $PanelContainerLogin/VBoxContainer/MarginContainer/VBoxContainer/input_correo
@onready var panelprofile = $PanelContainerProfile

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	button_closed.pressed.connect(_closed_perfil_lsg)
	button_send.pressed.connect(_check_credentials)
	

func _check_credentials() -> void:
	print("user: " + user_input.text)
	print("correo: " + correo_input.text)
	
	user_input.text = ""
	correo_input.text = ""
	
	if user_input.text == "test" and correo_input.text == "test@gmail.com":
		panelprofile.visible = true
		

'''Método que manda la señal para el perfil'''
func _closed_perfil_lsg():
	emit_signal("closed_perfil_lsg")
	panelprofile.visible = false
