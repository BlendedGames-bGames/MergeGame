extends Node2D
class_name UIWorld

var lsg_open : bool = false

# Referencias a nodos
@onready var button_toboard : Button = $UI/CanvasLayer/ButtonToBoard

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	button_toboard.pressed.connect(button_to_board)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass



'''Método para ir a board'''
func button_to_board():
	get_tree().change_scene_to_file("res://UI/Board/UIBoard.tscn")
