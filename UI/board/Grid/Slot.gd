extends Control
class_name Slot

# Señales
signal item_clicked(item: ItemBase, slot: Slot) # cuando se clickea un item
signal item_to_grid(item: ItemBase)
signal item_drop_attempt(from_slot: Slot, mouse_pos: Vector2, duration_ms: int)

# Otras variables
var slot_item : ItemBase; # item del slot

# arrastrar y soltar
var dragging : bool = false # indica si actualmente se está arrastrando un ítem.
var original_icon_pos : Vector2 # posición original del ícono antes de empezar a arrastrarlo.

# click
var click_start_pos : Vector2 = Vector2.ZERO
var drag_threshold : int = 24  # umbral de arrastre, para diferenciar entre click y arrastres

var is_click : bool = true

# creado para ver la animación de generator
var ready_generator_tween : Tween

# Referencias a nodos
@onready var icono_item : TextureRect = $ButtonSlot/IconoItem; 
@onready var bloqueo_item : TextureRect = $ButtonSlot/BloqueoItem 
@onready var bloqueo_item_completo : TextureRect = $ButtonSlot/BloqueoCompletoItem
@onready var button : Button = $ButtonSlot
@onready var cooldown_bar : TextureProgressBar = $ButtonSlot/CooldownBar
@onready var crown_overlay : TextureRect = %CrownOverlay
@onready var glow_overlay : TextureRect = %GlowOverlay

var icono_bloqueo : Texture2D
var icono_bloqueo_completo : Texture2D
var tex_slot : Texture2D
@onready var texture_slot : TextureRect = $TextureRectSlot

var drag_started_ms := 0

func _ready() -> void:
	button.button_down.connect(_on_button_down)
	button.button_up.connect(_on_button_up)
	button.pressed.connect(on_slot_clicked)
	cooldown_bar.radial_initial_angle = -90.0
	icono_item.pivot_offset = icono_item.size / 2
	
func _process(_delta):
	if dragging:
		var dist = click_start_pos.distance_to(get_global_mouse_position())
		# Detecta cuando deja de ser click y pasa a drag
		if is_click:
			if dist > drag_threshold:
				is_click = false
		# SOLO mover el item si ya es drag real
		if !is_click:
			var target_pos = get_global_mouse_position() - (icono_item.size / 2)
			icono_item.global_position = icono_item.global_position.lerp(
				target_pos,
				0.35
			)
	if slot_item is ItemGenerator or slot_item is LimitedGenerator:
		if dragging:
			cooldown_bar.visible = false
			glow_overlay.visible = false
			_stop_ready_animation()
		else:
			update_cooldown_visual()
	else:
		cooldown_bar.visible = false
		cooldown_bar.value = 0.0

		
	if slot_item is ItemBase and not slot_item.get_item_is_fusion():
		if dragging:
			crown_overlay.visible = false
		else:
			crown_overlay.visible = true
		
'''Método que se dispara cuando se presiona'''
func _on_button_down() -> void:
	if is_slot_empty() or get_slot_bloqueo() != null or get_slot_bloqueo_completo() != null:
		return
				
	drag_started_ms = Time.get_ticks_msec()
				
	click_start_pos = get_global_mouse_position()
	is_click = true
	dragging = true
	
	original_icon_pos = icono_item.global_position
	icono_item.z_index = 100
	
'''Método que se dispara al soltar el ratón'''
func _on_button_up() -> void:
	if !dragging:
		return

	dragging = false
	icono_item.z_index = 0
	
	# Si realmente fue drag
	if !is_click:
		var duration_ms := int(Time.get_ticks_msec() - drag_started_ms)
		# Se envia item a grid para que decida que hacer con el item
		emit_signal("item_drop_attempt", self, get_global_mouse_position(), duration_ms)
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
	if slot_item != null and slot_item.is_item_generator():
		var gen : ItemGenerator = slot_item
		gen.update_state_from_time()
		var remaining = gen.get_remaining_cooldown()

		if remaining > 0:
			cooldown_bar.visible = true
			cooldown_bar.value = lerp(cooldown_bar.value, remaining / gen.cooldown_max, 0.2)
			_stop_ready_animation()
		else:
			cooldown_bar.visible = false
			cooldown_bar.value = 0.0
			if !dragging: # <-- condición extra
				_start_ready_animation()
	elif slot_item is LimitedGenerator:
		# solo animación porque no ocupa progress bar
		cooldown_bar.visible = false
		cooldown_bar.value = 0.0
		if !dragging:
			_start_ready_animation()
			
	else:
		cooldown_bar.visible = false
		_stop_ready_animation()


func _start_ready_animation():
	if ready_generator_tween and ready_generator_tween.is_running():
		return # ya está corriendo
	if bloqueo_item_completo.texture != null or bloqueo_item.texture != null:
		return # no se puede ver mientras esta bloqueado
	glow_overlay.visible = true
	ready_generator_tween = create_tween()
	ready_generator_tween.set_loops()
	ready_generator_tween.tween_property(glow_overlay, "modulate:a", 0.8, 0.6) # aparece con transparencia suave
	ready_generator_tween.tween_property(glow_overlay, "modulate:a", 0.5, 1.0) # mantiene brillo tenue más tiempo
	ready_generator_tween.tween_property(glow_overlay, "modulate:a", 0.1, 1.2) # se desvanece lentamente sin desaparecer

func _stop_ready_animation():
	if ready_generator_tween:
		ready_generator_tween.kill()
		ready_generator_tween = null
	glow_overlay.visible = false
	
func set_texture_slot():
	texture_slot.texture = tex_slot
	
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

func get_slot_bloqueo_completo() -> Texture2D: 
	return bloqueo_item_completo.texture	

'''Método para asignar un bloqueo'''
func set_slot_bloqueo() -> void:
	bloqueo_item.texture = icono_bloqueo
	
func set_slot_bloqueo_completo() -> void:
	bloqueo_item_completo.texture = icono_bloqueo_completo
	
'''Método para eliminar bloqueo'''
func empty_slot_bloqueo() -> void:
	bloqueo_item.texture = null

func empty_slot_bloqueo_completo() -> void:
	bloqueo_item_completo.texture = null
	
'''Método para vaciar un item del slot'''
func empty_slot() -> void:
	if not is_slot_empty():
		icono_item.texture = null
		slot_item = null
	
'''Método que cambia color del slot seleccionado'''
func set_selected(active: bool) -> void:
	if active:
		texture_slot.modulate = Color(0.669, 0.945, 0.93, 1.0) # celeste claro
	else:
		texture_slot.modulate = Color(1, 1, 1) # blanco normal

'''Método para hacer animación para cuando se selecciona un slot'''
func play_select_feedback() -> void:
	var tween = create_tween()
	icono_item.scale = Vector2.ONE
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(icono_item, "scale", Vector2(1.04, 1.04), 0.10)
	tween.tween_property(icono_item, "scale", Vector2.ONE, 0.14)
