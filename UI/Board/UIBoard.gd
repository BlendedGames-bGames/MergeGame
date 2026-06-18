extends Node2D
class_name UIBoard

# Otras variables
var panel_store

# Referencias a nodos
@onready var canvaslayer : CanvasLayer = $CanvasLayer
@onready var board: Grid = $CanvasLayer/Grid
@onready var itemdata : ItemData = $CanvasLayer/BottomBar/ItemData
@onready var contentscrollview : ContentScrollView = $CanvasLayer/ContentScrollView
@onready var storage = $CanvasLayer/BottomBar/Storage
@onready var button_world : Button = $CanvasLayer/BottomBar/World
@onready var header : Header = $CanvasLayer/Header
@onready var button_inventory : Button = $CanvasLayer/BottomBar/ButtonInventory
@onready var inv = $CanvasLayer/Inventory
@onready var background_board = %BackgroundBoard
@onready var modal_info_item : ModalInfoItem = $CanvasLayer/ModalInfoItem

func _ready() -> void:
	_init_references()
	_load_world()
	_connect_signals()
	button_world.pressed.connect(button_to_world)
		
func _connect_signals():
	# Señales de board con item data
	board.item_selected.connect(itemdata.show_item)
	itemdata.item_sold.connect(board.delete_item_to_grid)
	
	# Señales de grid e itemdata para contentscrollview
	board.grid_updated.connect(contentscrollview._on_grid_updated)
	itemdata.grid_updated.connect(contentscrollview._on_grid_updated)
	
'''Método que busca referencias'''
func _init_references():
	panel_store = header.get_node("LoggerLSG/PanelContainerStore")
	
'''Método que carga mundo'''
func _load_world():
	ManagerConfig.world_loaded.connect(_on_world_loaded)

	# Buscar el world_entry que corresponde al mundo actual
	var selected_entry: Dictionary = {}
	for world_data in config.list_worlds:
		if (world_data.has("res") and world_data["res"] == config.current_world_res) \
		or (world_data.has("json") and world_data["json"] == config.current_world_res):
			selected_entry = world_data
			break

	if selected_entry.is_empty():
		push_error("No se encontró world_entry para: " + config.current_world_res)
		return

	# Ahora sí cargar con path + entry
	ManagerConfig.load_world(config.current_world_res, selected_entry)

	
func _on_world_loaded():
	Manageruser.load_global()
	Managernarrative.load_story()
	
	# Crear estructura visual/lógica
	_setup_grids()
	_setup_task()
	_setup_stack()
	# Cargar datos
	ManagerGrids.load_game()
	if Managerorder.list_order.is_empty():
		Managerorder.refill_orders()
	await get_tree().process_frame
	# reconstruir ordenes
	contentscrollview.rebuild_orders()
	# sincronizar ui
	board.sync_ui()
	inv.sync_inventory_ui()
	contentscrollview.update_change_icon()
	
'''Método que configura la grilla de MAIN e INVENTORY'''
func _setup_grids() -> void:
	# MAIN
	var tipo_main = ManagerGrids.GridType.MAIN
	var grid_main = ManagerGrids.get_grid(tipo_main)
	
	# INVENTORY
	var tipo_inv = ManagerGrids.GridType.INVENTORY
	var grid_inv = ManagerGrids.get_grid(tipo_inv)
	
	# Configurar referencias
	board.set_inventory_button(button_inventory)
	board.set_tipo_grid(tipo_main)
	board.set_grid_items(grid_main)
	
	button_inventory.add_to_group("inventory_button")
	button_inventory.pressed.connect(inv._open_inventory)
	inv.set_tipo_grid(tipo_inv)
	inv.set_grid_items(grid_inv)
	
	itemdata.open_modal_info.connect(modal_info_item.open_modal)
	itemdata.closed_modal_info.connect(modal_info_item.closed_modal)
	
	contentscrollview.open_modal_info_item.connect(modal_info_item.open_modal)
	
	# Conectar señales entre grillas
	inv.item_to_grid.connect(board.add_item_to_grid)
	board.item_to_inventory.connect(inv.add_item_to_inventory)
	
	if ManagerConfig.world_config and ManagerConfig.world_config.texture_board_world != null:
		background_board.texture = ManagerConfig.world_config.texture_board_world
	
	for slot in board.slots:
		if ManagerConfig.world_config and ManagerConfig.world_config.bloqueo_parcial and ManagerConfig.world_config.texture_slot:
			slot.icono_bloqueo = ManagerConfig.world_config.bloqueo_parcial
			slot.icono_bloqueo_completo = ManagerConfig.world_config.bloqueo_completo
			slot.tex_slot = ManagerConfig.world_config.texture_slot
			slot.set_texture_slot()
			
	for slot in inv.slots:
		if ManagerConfig.world_config and ManagerConfig.world_config.texture_slot_inv:
			slot.tex_slot = ManagerConfig.world_config.texture_slot_inv
			slot.set_texture_slot()
	
	# Sincronizar lo visual
	board.sync_ui()
	inv.sync_inventory_ui()
	
'''Método que configura las tareas'''
func _setup_task():
	contentscrollview.remove_element_to_grid.connect(board.delete_item_to_grid)
	contentscrollview._on_grid_updated()
	contentscrollview.update_change_icon()
	
'''Método que configura el stack'''
func _setup_stack():
	# Señales de grid a stack y de stack a contentscrollview
	board.stack_complete.connect(contentscrollview.change_icon_stack)
	contentscrollview.add_element_to_grid.connect(board.stack_add_item)
	panel_store.item_redeemed.connect(_update_stack)
	
func _update_stack():
	contentscrollview.update_change_icon()
	
'''Método para ir a world'''
func button_to_world():
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/freesound_gamestudio-button-394464.ogg"))
	get_tree().change_scene_to_file("res://ui/modalStory/StoryHub.tscn")
