extends Node
class_name ManagerItem

var items := {
	"cafe1": preload("res://Resouces/Items/cafe1.tres"),
	"cafe2": preload("res://Resouces/Items/cafe2.tres"),
	"cafe3": preload("res://Resouces/Items/cafe3.tres"),
	"cafe4": preload("res://Resouces/Items/cafe4.tres"),
	"pan1": preload("res://Resouces/Items/pan1.tres"),
	"pan2": preload("res://Resouces/Items/pan2.tres"),
	"pan3": preload("res://Resouces/Items/pan3.tres"),
	"pan4": preload("res://Resouces/Items/pan4.tres"),
	"generator_cafe": preload("res://Resouces/ItemsGenerator/generator-cafe.tres"),
	"generator_pan": preload("res://Resouces/ItemsGenerator/generator-pan.tres"),
	"duplicator1": preload("res://Resouces/PowerUps/item-duplicator1.tres"),
	"generator_duplicator": preload("res://Resouces/ItemsGenerator/generator-duplicator.tres")
}

func get_item(id: String):
	return items.get(id)
