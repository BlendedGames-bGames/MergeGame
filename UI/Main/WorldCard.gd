extends Control
class_name WorldCard

signal world_selected(world_res: String)

@export var world_name: String = ""
@export var world_texture: Texture2D = null
@export var world_res: String = ""
@export var world_dir: String = ""

@onready var button_entry: Button = %ButtonEntryWorld
@onready var name_world: Label = %LabelNameWorld
@onready var texture_world: TextureRect = %TextureCardWorld

func _ready():
	button_entry.pressed.connect(_entry_world)
	name_world.text = world_name
	texture_world.texture = world_texture
	
func _entry_world():
	print("ENTRAR A MUNDO:", world_res)
	
	emit_signal("world_selected", world_res)
