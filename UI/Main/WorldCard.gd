extends Control
class_name WorldCard

signal world_selected(world_config: WorldConfig)

var world_config: WorldConfig

@onready var button_entry: Button = %ButtonEntryWorld
@onready var name_world: Label = %LabelNameWorld
@onready var texture_world: TextureRect = %TextureCardWorld

func _ready():
	button_entry.pressed.connect(_entry_world)

func setup(world_config_in: WorldConfig) -> void:
	world_config = world_config_in
	# Mostrar datos en la UI
	name_world.text = world_config.name_world
	print("world_config.texture_world: ", world_config.texture_world)
	texture_world.texture = world_config.texture_world

func _entry_world():
	print("ENTRAR A MUNDO:", world_config.name_world)
	emit_signal("world_selected", world_config)
