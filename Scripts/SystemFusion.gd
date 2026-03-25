extends Node
class_name SystemFusion;

'''
Reglas de fusión

Primero se identifica el tipo de clasificación del ítem. A continuación, para 
cada nivel definido, se especifica el recurso correspondiente al ítem de nivel 
superior que se genera en caso de cumplirse la regla de fusión.

'''
# Diccionario de reglas de fusión
var rules_fusion = {
	"pan": {
		0: preload("res://Resouces/Items/pan1.tres"),
		1: preload("res://Resouces/Items/pan2.tres"),
		2: preload("res://Resouces/Items/pan3.tres"),
		3: preload("res://Resouces/Items/pan4.tres")
	},
	"cafe": {
		0: preload("res://Resouces/Items/cafe1.tres"),
		1: preload("res://Resouces/Items/cafe2.tres"),
		2: preload("res://Resouces/Items/cafe3.tres"),
		3: preload("res://Resouces/Items/cafe4.tres")
	}
}

'''
Reglas de fusión avanzadas (combinación de items)
Formato clave: "id_a+id_b"
'''
var fusion_recipes = {
	# Ejemplo mismo tipo (opcional, puedes no repetirlos)
	#"pan1+pan1": preload("res://Resouces/Items/pan1.tres"),
	
	# Ejemplo distintos tipos
	"cafe1+pan1": preload("res://Resouces/Items/cafe3.tres"),
}

'''Método para normalizar ids'''
func _normalize_id(id: String) -> String:
	return id.strip_edges().to_lower()

'''
Método que genera una clave única para combinación (A+B)
'''
func _get_fusion_key(item_a: ItemBase, item_b: ItemBase) -> String:
	var key_a = _normalize_id(item_a.get_item_id())
	var key_b = _normalize_id(item_b.get_item_id())
	
	if key_a < key_b:
		return key_a + "+" + key_b
	else:
		return key_b + "+" + key_a

'''Método que verifica si se pueden fusionar dos item's'''
func is_fusion(item_a: ItemBase, item_b: ItemBase) -> Dictionary:
		
	# Primero se revisan las combinaciones de power up's 
	var power_results = _resolver_power_up(item_a, item_b)
	if power_results.size() > 0:
		return {
			"type": "power",
			"items": power_results
		}
	
	# Validación base
	if not item_a.get_item_is_fusion() or not item_b.get_item_is_fusion():
		return {}
	
	# Revisar sistema avanzado (basado en combinaciones)
	var key = _get_fusion_key(item_a, item_b)
	if fusion_recipes.has(key):
		print("FUSIÓN AVANZADA")
		return {
			"type": "fusion",
			"items": [fusion_recipes[key]]
		}
	
	# Sistema clásico 
	if item_a.get_item_tipo() == item_b.get_item_tipo() \
		and item_a.get_item_nivel() == item_b.get_item_nivel():
			print("FUSIÓN CLÁSICA")
			return {
				"type": "fusion",
				"items": [get_fusion_result(item_a.get_item_tipo(), item_a.get_item_nivel())]
			}
	
	return {}
	
'''Método que entrega el item del siguiente nivel'''
func get_fusion_result(tipo: String, nivel: int) -> ItemBase:
	if rules_fusion.has(tipo) and rules_fusion[tipo].has(nivel):
		return rules_fusion[tipo][nivel]
	return null
	
'''Método que entrega el nivel inferior'''
func get_lower_level(item: ItemBase) -> ItemBase:
	if item.nivel > 0:
		var nivel_temp = item.nivel - 1;
		return get_fusion_result(item.tipo, nivel_temp)
	return null


'''Método para aplicar power up's'''
func _resolver_power_up(item_a: ItemBase, item_b: ItemBase) -> Array:
	
	if item_a is ItemModifier:
		return item_a.apply_to(item_b)
		
	if item_b is ItemModifier:
		return item_b.apply_to(item_a)
		
	return []
