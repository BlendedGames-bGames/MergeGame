extends Control

#señal
signal closed_perfil_lsg()

# referencias nodos
@onready var logger_lsg = $"."
@onready var button_send = $PanelContainer/VBoxContainer/MarginContainer/VBoxContainer/ButtonOnSesionLSG
@onready var button_closed : Button = $PanelContainer/VBoxContainer/MarginContainer2/HBoxContainer/ButtonClosed
@onready var user_input = $PanelContainer/VBoxContainer/MarginContainer/VBoxContainer/input_user
@onready var correo_input = $PanelContainer/VBoxContainer/MarginContainer/VBoxContainer/input_correo

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	button_closed.pressed.connect(_closed_perfil_lsg)
	button_send.pressed.connect(_check_credentials)
	

func _check_credentials() -> void:
	print("user: " + user_input.text)
	print("correo: " + correo_input.text)
	
	user_input.text = ""
	correo_input.text = ""


'''Método que manda la señal para el perfil'''
func _closed_perfil_lsg():
	emit_signal("closed_perfil_lsg")
