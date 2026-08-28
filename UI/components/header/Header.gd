extends Control
class_name Header

@onready var btn_profile_lsg : Button = %ButtonProfileLSG
@onready var label_energy: Label = %LabelEnergy
@onready var label_energy_time: Label = %LabelEnergyTime
@onready var label_coin : Label = %LabelCoin
@onready var label_level: Label = %LabelLevel
@onready var label_aviso : Label = %LabelAvisoHeader
@onready var circle_progress : TextureProgressBar = $HBoxContainer/TextureLevel

@onready var canvas = $".."

@onready var logger_instance : Control = $StoreLSG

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
	var tween = create_tween()
	tween.tween_property(label_level, "scale", Vector2(1.3, 1.3), 0.15)
	tween.tween_property(label_level, "scale", Vector2(1.0, 1.0), 0.15)
	# Reiniciar barra al subir de nivel
	circle_progress.max_value = Manageruser._exp_required_for_next_level()
	circle_progress.value = Manageruser.exp
	# Aviso genérico
	_show_grid_full_message("¡Subiste a nivel " + str(new_level) + "!")

func _on_exp_changed(delta: float) -> void:
	if delta <= 0: return
	# Actualizar progreso circular
	circle_progress.max_value = Manageruser._exp_required_for_next_level()
	circle_progress.value = Manageruser.exp
	# Mostrar aviso genérico
	_show_grid_full_message("+" + str(int(delta)) + " EXP")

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


func _show_grid_full_message(text : String):
	label_aviso.text = text
	label_aviso.visible = true
	label_aviso.modulate.a = 1.0
	label_aviso.position.y = 200  # posición inicial
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	# Animación de salto hacia arriba
	tween.tween_property(label_aviso, "position:y", 160, 0.4)
	# Espera un poco arriba
	tween.tween_interval(0.8)
	# Fade out mientras baja un poco
	tween.tween_property(label_aviso, "modulate:a", 0.0, 0.6)
	tween.tween_property(label_aviso, "position:y", 180, 0.6)
	tween.finished.connect(func():
		label_aviso.visible = false
	)
