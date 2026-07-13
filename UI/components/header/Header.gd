extends Control
class_name Header

@onready var btn_profile_lsg : Button = %ButtonProfileLSG
@onready var label_energy: Label = %LabelEnergy
@onready var label_energy_time: Label = %LabelEnergyTime
@onready var label_coin : Label = %LabelCoin
@onready var label_level: Label = %LabelLevel
@onready var label_aviso_exp : Label = %LabelAvisoExp
@onready var label_aviso_level : Label = %LabelAvisoLevel
@onready var circle_progress : TextureProgressBar = $HBoxContainer/TextureLevel

@onready var canvas = $".."

@onready var logger_instance : Control = $LoggerLSG
var store_scene = load("res://core/LSG/LoggerLSG.tscn")
var open_lsg : bool = false

func _ready() -> void:
	# Conexión de señales 
	if Manageruser:
		Manageruser.energy_changed.connect(_on_energy_changed)
		Manageruser.coin_changed.connect(_on_coin_changed)
		Manageruser.level_up.connect(_on_level_up)
		Manageruser.exp_changed.connect(_on_exp_changed)
		
		# Configuración inicial
		circle_progress.min_value = 0
		circle_progress.max_value = Manageruser._exp_required_for_next_level()
		circle_progress.value = Manageruser.exp
		
		# Inicialización manual
		_on_energy_changed(Manageruser.get_total_energy())
		_on_coin_changed(Manageruser.coin)
		label_level.text = "Lv " + str(Manageruser.level)
		label_energy.add_theme_color_override("font_color", Color(0,0,0,1)) # negro inicial
	
	btn_profile_lsg.pressed.connect(_on_open_profile)
	
	for notice in Manageruser.consume_notices():
		if notice.type == "exp":
			_on_exp_changed(notice.value)
		elif notice.type == "level":
			_on_level_up(notice.value)


func _process(_delta: float) -> void:
	_update_energy_countdown()

func _on_energy_changed(new_value: float) -> void:
	# Mostrar directamente el total (base + bonus)
	label_energy.text = str(int(Manageruser.get_total_energy()))
	var tween = create_tween()
	
	if Manageruser.get_total_energy() == 0:
		label_energy.add_theme_color_override("font_color", Color.RED)
	else:
		label_energy.remove_theme_color_override("font_color")
	
	tween.tween_property(label_energy, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(label_energy, "scale", Vector2(1.0, 1.0), 0.1)

func _on_coin_changed(new_value: float) -> void:
	label_coin.text = str(int(new_value))

func _on_level_up(new_level: int) -> void:
	label_level.text = "Lv " + str(new_level)
	# Animación de pop
	var tween = create_tween()
	tween.tween_property(label_level, "scale", Vector2(1.3, 1.3), 0.15)
	tween.tween_property(label_level, "scale", Vector2(1.0, 1.0), 0.15)
	_show_level_notice(new_level)
	# Reiniciar barra al subir de nivel
	circle_progress.max_value = Manageruser._exp_required_for_next_level()
	circle_progress.value = Manageruser.exp

func _show_level_notice(new_level: int) -> void:
	label_aviso_level.text = "¡Subiste a nivel " + str(new_level) + "!"
	label_aviso_level.visible = true
	label_aviso_level.modulate.a = 1.0
	label_aviso_level.scale = Vector2(1.0, 1.0)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	# Pop inicial
	tween.tween_property(label_aviso_level, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_property(label_aviso_level, "scale", Vector2(1.0, 1.0), 0.2)
	# Mantener visible un momento
	tween.tween_interval(1.5)
	# Fade out y pequeño movimiento hacia arriba
	tween.tween_property(label_aviso_level, "modulate:a", 0.0, 0.6)
	tween.tween_property(label_aviso_level, "position:y", label_aviso_level.position.y - 20, 0.6)
	tween.finished.connect(func():
		label_aviso_level.visible = false
	)

func _on_exp_changed(delta: float) -> void:
	if delta <= 0: return
	label_aviso_exp.text = "+" + str(int(delta)) + " EXP"
	label_aviso_exp.visible = true
	label_aviso_exp.modulate.a = 1.0
	label_aviso_exp.scale = Vector2(1.0, 1.0)
		
	# Actualizar progreso circular
	circle_progress.max_value = Manageruser._exp_required_for_next_level()
	circle_progress.value = Manageruser.exp
	
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(label_aviso_exp, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_property(label_aviso_exp, "scale", Vector2(1.0, 1.0), 0.2)
	tween.tween_interval(1.0)
	tween.tween_property(label_aviso_exp, "modulate:a", 0.0, 0.6)
	tween.tween_property(label_aviso_exp, "position:y", label_aviso_exp.position.y - 20, 0.6)
	tween.finished.connect(func():
		label_aviso_exp.visible = false
	)

func _update_energy_countdown() -> void:
	var remaining_s = Manageruser.time_to_next_energy()
	if remaining_s <= 0:
		label_energy_time.visible = false
		label_energy_time.text = "00:00"
	else:
		label_energy_time.visible = true
		label_energy_time.text = _format_time(remaining_s)

func _format_time(seconds: int) -> String:
	var m := seconds / 60
	var s := seconds % 60
	return "%02d:%02d" % [m, s]

func _on_open_profile() -> void:
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	logger_instance.visible = true
	
	
func _on_close_profile() -> void:
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	logger_instance.visible = false
