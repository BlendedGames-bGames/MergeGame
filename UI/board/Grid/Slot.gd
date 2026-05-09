extends PanelContainer
class_name Slot

# Señales
signal item_clicked(item: ItemBase, slot: Slot) # cuando se clickea un item
signal item_to_grid(item: ItemBase)
signal item_drop_attempt(from_slot: Slot, mouse_pos: Vector2)

# Otras variables
var slot_item : ItemBase; # item del slot

# arrastrar y soltar
var dragging : bool = false # indica si actualmente se está arrastrando un ítem.
var drag_offset : Vector2 = Vector2.ZERO # guarda la diferencia entre la posición del ícono y la posición del mouse en el momento de iniciar el arrastre
var original_icon_pos : Vector2 # posición original del ícono antes de empezar a arrastrarlo.

# click
var click_start_pos : Vector2 = Vector2.ZERO
var drag_threshold : int = 10  # umbral de arrastre, para diferenciar entre click y arrastres
var is_click : bool = true

# Referencias a nodos
@onready var icono_item : TextureRect = $ButtonSlot/IconoItem; 
@onready var bloqueo_item : TextureRect = $ButtonSlot/BloqueoItem 
@onready var button : Button = $ButtonSlot
@onready var cooldown_bar : TextureProgressBar = $ButtonSlot/CooldownBar
var icono_bloqueo = ResourceLoader.load("res://Assets/bloqueo.png") as Texture2D
@onready var texture_slot : TextureRect = $TextureRectSlot

func _ready() -> void:
	button.button_down.connect(_on_button_down)
	button.button_up.connect(_on_button_up)
	button.pressed.connect(on_slot_clicked)
	cooldown_bar.radial_initial_angle = -90.0
	
func _process(_delta):
	if dragging:
		
		# Calcula la distancia entre el punto donde se inició el clic
		var dist = click_start_pos.distance_to(get_global_mouse_position())
		
		# Si es un arrastre
		if is_click:
			dist = click_start_pos.distance_to(get_global_mouse_position())
			if dist > drag_threshold:
				is_click = false
			
		# Actualiza la posición global del ícono para que siga al puntero
		icono_item.global_position = icono_item.global_position.lerp( 
			get_global_mouse_position() + drag_offset, 0.35)
		
	# actualiza el temporizador visual de los generadores
	if slot_item is ItemGenerator:
		if dragging:
			cooldown_bar.visible = false
		else:
			update_cooldown_visual()

		
		
'''Método que se dispara cuando se presiona'''
func _on_button_down() -> void:
	# Si no hay item en slot o hay bloqueo no se hace nada
	if is_slot_empty() or get_slot_bloqueo() != null:
		return
	
	on_slot_clicked()
				
	click_start_pos = get_global_mouse_position() # determina la posición del puntero incial
	is_click = true
	dragging = true
	original_icon_pos = icono_item.global_position
	drag_offset = icono_item.global_position - get_global_mouse_position()
	icono_item.z_index = 100 # el icono está sobre z de la grid
	

	
'''Método que se dispara al soltar el ratón'''
func _on_button_up() -> void:
	if !dragging:
		return
	
	dragging = false
	icono_item.z_index = 0
	
	# Se envia item a grid para que decida que hacer con el item
	emit_signal("item_drop_attempt", self, get_global_mouse_position())
	_cancel_drop()
	
	
'''Método para cancelar un arrastre. Restaura la posición original del ícono'''
func _cancel_drop() -> void:
	icono_item.global_position = original_icon_pos
	
'''Método para cuando se hace un click sobre un item'''
func on_slot_clicked() -> void:
	# Si no hay item en slot no se hace nada
	if is_slot_empty():
		return
		
	# Si se hizo click en un slot de inventario con item se devuelve el item a la grilla
	if self.is_in_group("ui_slot_inventory") and slot_item != null:
		emit_signal("item_to_grid", slot_item)
		return
	
	# en caso contrario se envia a la grilla
	emit_signal("item_clicked", slot_item, self)
			
	
'''Método para actualizar el dibujo de tiempo de los generadores'''
func update_cooldown_visual() -> void:
	#print(cooldown_bar.value)
	if slot_item != null and slot_item.is_item_generator():
		
		var gen : ItemGenerator = slot_item
		gen.update_state_from_time()  # actualizo tiempo y obtengo el tiempo restante
		var remaining = gen.get_remaining_cooldown()
		
		if remaining > 0:
			cooldown_bar.visible = true
			cooldown_bar.value = lerp(cooldown_bar.value, remaining / gen.cooldown_max, 0.2)
		else:
			cooldown_bar.visible = false
			cooldown_bar.value = 0.0
			
	else:
		cooldown_bar.visible = false
	
'''Método que verifica si hay item en el slot'''
func is_slot_empty() -> bool: 
	return slot_item == null;
	
func get_slot_item() -> ItemBase: 
	return slot_item
	
'''Método para asignar un item a un slot'''
func set_slot(item: ItemBase) -> void:
	slot_item = item
	icono_item.texture = item.get_item_icono();
		
func get_slot_bloqueo() -> Texture2D: 
	return bloqueo_item.texture	

'''Método para asignar un bloqueo'''
func set_slot_bloqueo() -> void:
	bloqueo_item.texture = icono_bloqueo
	
'''Método para eliminar bloqueo'''
func empty_slot_bloqueo() -> void:
	bloqueo_item.texture = null
	
'''Método para vaciar un item del slot'''
func empty_slot() -> void:
	if not is_slot_empty():
		icono_item.texture = null
		slot_item = null
	
'''Método que cambia color del slot seleccionado'''
func set_selected(active: bool) -> void:
	if active:
		self.modulate = Color(0.669, 0.945, 0.93, 1.0) # celeste claro
	else:
		self.modulate = Color(1, 1, 1) # normal
