extends Control
class_name WorldCard

signal world_selected(world_res: String)

# Datos exportados (se asignan desde fuera)
@export var world_name: String = ""
@export var world_texture: Texture2D = null
@export var world_res: String = ""
@export var world_dir: String = ""

# Nodos internos
@onready var button_entry: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonEntry
@onready var name_world: Label = $PanelContainer/MarginContainer/VBoxContainer/LabelWorld
@onready var texture_world: TextureRect = $PanelContainer/TextureRectWorld

func _ready():
	button_entry.pressed.connect(_entry_world)
	name_world.text = world_name
	texture_world.texture = world_texture
	
func _entry_world():
	print("ENTRAR A MUNDO:", world_res)
	emit_signal("world_selected", world_res)
	config.current_world_res = world_res
	config.current_world_dir = world_dir
	get_tree().change_scene_to_file("res://UI/modalStory/StoryHub.tscn")
	
