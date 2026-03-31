extends PanelContainer
class_name ResourcesData

var lsg_open : bool = false

# Referencias a nodos
@onready var energy_label : Label = $MarginContainer/HBoxContainer3/HBoxContainer/energy_label
@onready var coin_label : Label = $MarginContainer/HBoxContainer3/coin/coin_label
@onready var level_label : Label = $MarginContainer/HBoxContainer3/TextureRect/level_label
@onready var timer : Timer = $Timer
@onready var button_lsg = $MarginContainer/HBoxContainer3/ButtonLSG
@onready var area_logger = $"../AreaLogger"
@onready var logger_lsg = $"../LoggerLSG"

# averiguar una mejor manera de actualiza el tiempo
func _ready() -> void:
	timer.timeout.connect(_update_energy_label)
	_update_energy_label()
	_update_label_coin()
	_update_label_level()
	button_lsg.pressed.connect(_open_perfil_lsg)
	logger_lsg.closed_perfil_lsg.connect(_closed_perfil_lsg)
	area_logger.gui_input.connect(_on_overlay_clicked)
	
'''Método que actualiza los label de ResoucesData'''
func _update_label_coin() -> void:
	coin_label.text = str(Manageruser.get_coin())
	
func _update_label_level() -> void:
	level_label.text = "LV " + str(Manageruser.get_level())

func _update_energy_label() -> void:
	var energy = Manageruser.get_energy()
	var time_left = Manageruser.time_to_next_energy()
	energy_label.text = str(energy) + "\n" + _format_time(time_left)
	
'''Método que transforma los segundos en un formato de minutos::segundos'''
func _format_time(seconds: int) -> String:
	var m = seconds / 60.0
	var s = seconds % 60
	return "%02d:%02d" % [m, s]

'''Abrir el perfil para iniciar sesión LSG'''
func _open_perfil_lsg():
	if not lsg_open:
		logger_lsg.visible = true
		area_logger.visible = true
		
	else:
		logger_lsg.visible = false
		area_logger.visible = false
		
	lsg_open = !lsg_open

func _closed_perfil_lsg():
	logger_lsg.visible = false
	area_logger.visible = false
	lsg_open = false

func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_perfil_lsg()
