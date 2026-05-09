extends Control
class_name Header

@onready var btn_profile_lsg : Button = %ButtonProfileLSG
@onready var label_energy: Label = %LabelEnergy
@onready var label_energy_time: Label = %LabelEnergyTime
@onready var label_coin : Label = %LabelCoin

func _ready() -> void:
	# Conexión de señales 
	if Manageruser:
		Manageruser.energy_changed.connect(_on_energy_changed)
		Manageruser.coin_changed.connect(_on_coin_changed)
		
		# Inicialización manual
		_on_energy_changed(Manageruser.energy)
		_on_coin_changed(Manageruser.coin)
	
	btn_profile_lsg.pressed.connect(_on_open_profile)

func _process(_delta: float) -> void:
	_update_energy_countdown()

func _on_energy_changed(new_value: float) -> void:
	label_energy.text = str(int(new_value))
	var tween = create_tween()
	tween.tween_property(label_energy, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(label_energy, "scale", Vector2(1.0, 1.0), 0.1)

func _on_coin_changed(new_value: float) -> void:
	label_coin.text = str(int(new_value))

func _update_energy_countdown() -> void:
	var remaining_s = Manageruser.time_to_next_energy()
	
	if remaining_s <= 0:
		label_energy_time.text = "00:00"
	else:
		label_energy_time.text = _format_time(remaining_s)

func _format_time(seconds: int) -> String:
	var m := seconds / 60
	var s := seconds % 60
	return "%02d:%02d" % [m, s]

func _on_open_profile() -> void:
	# Aquí llamarías a tu LoginModal o la lógica de NUBIA/LSG
	print("Abriendo perfil...")
	Manageruser.subtract_energy(10)
