extends Control


var panelstories_open = false

@onready var area = $Area
@onready var panelstories = $PanelContainerStories
@onready var buttonbook = $ControlBook/ButtonBook

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	buttonbook.pressed.connect(_open_panelstories)
	area.gui_input.connect(_on_overlay_clicked)
	
	var button_closed = get_node("PanelContainerStories/MarginContainer/VBoxContainer/ButtonClosed")
	button_closed.pressed.connect(_closed_panelstories)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _closed_panelstories():
	panelstories.visible = false
	panelstories_open = false
	area.visible = false

func _open_panelstories():
	if not panelstories_open:
		panelstories.visible = true
		area.visible = true
	else:
		panelstories.visible = false
		area.visible = false
		
	panelstories_open = !panelstories_open

	
func _on_overlay_clicked(event):
	if event is InputEventMouseButton and event.pressed:
		_closed_panelstories()
