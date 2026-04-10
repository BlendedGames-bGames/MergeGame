extends PanelContainer
class_name PanelStories


@onready var button_story : Button = $MarginContainer/VBoxContainer/ButtonStory

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.
	button_story.pressed.connect(_on_story)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_story():
	print("Comenzar!")
