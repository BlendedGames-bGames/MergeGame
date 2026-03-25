extends Node2D
class_name UIBoard

# Referencias a nodos
@onready var canvaslayer : CanvasLayer = $CanvasLayer
@onready var board: Grid = $CanvasLayer/Grid
@onready var itemdata : ItemData = $CanvasLayer/ItemData
@onready var topbar  = $CanvasLayer/TopBar
@onready var taskview : TaskView = $CanvasLayer/TaskView
@onready var storage = $CanvasLayer/Storage
@onready var button_world : Button = $CanvasLayer/World

func _ready() -> void:
	
	
	
	Managergrids.load_game()
	var resoucesdata = topbar.get_node("ResourcesData")
	var inv = storage.get_node("Inventory")

	if board.gridItems._is_grid_empty():
		print("Spaw items iniciales")
		_spawn_initial_items()
	
	taskview.add_tasks(6)
	
	# conectar señales
	button_world.pressed.connect(button_to_world)
	
	board.item_selected.connect(itemdata.show_item)
	itemdata.item_sold.connect(board.delete_item_to_grid)
	itemdata.update_label_coin.connect(resoucesdata._update_label_coin)
	
	taskview.task_complete.connect(resoucesdata._update_label_coin)
	taskview.remove_task_items_to_grid.connect(board.delete_items_to_grid)
	
	
	# REVISAR CUANDO LLAMAR A ACTUALIZAR PARA QUE LAS TAREAS REVISEN SI ESTAN O NO EN LA GRILLA
	board.grid_updated.connect(taskview._on_grid_updated)
	itemdata.grid_updated.connect(taskview._on_grid_updated)
	
	# refrescar items en ui
	_refresh_ui()
	taskview._on_grid_updated()
	
	inv.item_to_grid.connect(board.add_item_to_grid) # enviar item a grilla
	board.item_to_inventory.connect(inv.add_item_to_inventory)
	inv.sync_inventory_ui()
	
	
	# Esto es para verificar si las claves concuerdan, es DEBUG
	for id in Manageritem.items.keys():
		var resource = Manageritem.items[id]
		if resource.item_id != id:
			push_error("ID desincronizado: " + id + " != " + resource.item_id)
	
	
func _spawn_initial_items():
	var a = preload("res://Resouces/Items/pan1.tres")
	var b = preload("res://Resouces/Items/pan2.tres")
	var c = preload("res://Resouces/ItemsGenerator/generator-cafe.tres")
	var d = preload("res://Resouces/ItemsGenerator/generator-pan.tres")
	var e = preload("res://Resouces/PowerUps/item-duplicator1.tres")
	var f = preload("res://Resouces/ItemsGenerator/generator-duplicator.tres")

	var slot0 = board.gridContainer.get_child(0)
	var slot1 = board.gridContainer.get_child(1)
	var slot2 = board.gridContainer.get_child(2)
	var slot8 = board.gridContainer.get_child(8)

	board.add_item_to_grid(a, slot0, true, false)
	board.add_item_to_grid(a, slot1, true, false)
	board.add_item_to_grid(b, slot2, false, false)
	board.add_item_to_grid(c, slot8, false, false)
	board.add_item_to_grid(d, null, false, false)
	board.add_item_to_grid(e, null, false, false)
	board.add_item_to_grid(e, null, false, false)
	board.add_item_to_grid(f, null, false, false)

	Managergrids.request_save()


func _refresh_ui():
	board._sync_ui()
	
'''Método para ir a world'''
func button_to_world():
	get_tree().change_scene_to_file("res://Scenes/UIWorld.tscn")
	
