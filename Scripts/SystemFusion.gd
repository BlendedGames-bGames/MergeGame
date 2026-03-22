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

'''Método que verifica si se pueden fusionar dos item's'''
func is_fusion(item_a: ItemBase, item_b: ItemBase) -> bool:
	return item_a.get_item_is_fusion() == true and item_b.get_item_is_fusion() == true and item_a.get_item_tipo() == item_b.get_item_tipo() and item_a.get_item_nivel() == item_b.get_item_nivel();
		
'''Método que entrega el item del siguiente nivel'''
func get_fusion_result(tipo: String, nivel: int) -> ItemBase:
	if rules_fusion.has(tipo) and rules_fusion[tipo].has(nivel): # si existe el tipo y su clase
		return rules_fusion[tipo][nivel]; # retorna el recurso .tres del ítem
	return null	
