extends Control
class_name BookView 

signal open_panel(escena : SceneData)

var panelstories_open = false

@onready var area = $Area
@onready var panelstories = $PanelContainerStories
@onready var buttonbook = $ControlBook/ButtonBook

func _ready() -> void:
	buttonbook.pressed.connect(_open_panelstories)
	area.gui_input.connect(_on_overlay_clicked)
	
	var button_closed = get_node("PanelContainerStories/MarginContainer/VBoxContainer/ButtonClosed")
	button_closed.pressed.connect(_closed_panelstories)
	
	open_panel.connect(panelstories.load_panel)


func _closed_panelstories():
	panelstories.visible = false
	panelstories_open = false
	area.visible = false

func _open_panelstories():
	if not panelstories_open:
		panelstories.visible = true
		area.visible = true
		_setup_panelstories()
	else:
		panelstories.visible = false
		area.visible = false
		
	panelstories_open = !panelstories_open
	
func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_panelstories()
		
'''Método para colocar la información de al escena'''
func _setup_panelstories():
	var world = Managergrids.world_config
	var nro_escena = world.get_current_scene_index()
	
	print("nro de escena: ", nro_escena)
	var escena = world.get_story_scene(nro_escena)
	
	if escena != null:
		print("vacio o no: ", escena.nombre_archivo)
		emit_signal("open_panel", escena)
		
	else:
		print("NO HAY MÁS HISTORIA")
		_closed_panelstories()
