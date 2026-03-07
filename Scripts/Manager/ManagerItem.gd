extends Node
class_name ManagerItem

var items := {
	"agua1": preload("res://Resouces/Items/botella-agua1.tres"),
	"agua2": preload("res://Resouces/Items/botella-agua2.tres"),
	"agua3": preload("res://Resouces/Items/botella-agua3.tres"),
	"pan1": preload("res://Resouces/Items/pan1.tres"),
	"pan2": preload("res://Resouces/Items/pan2.tres"),
	"pan3": preload("res://Resouces/Items/pan3.tres"),
	"generator_agua": preload("res://Resouces/ItemsGenerator/generator-agua.tres"),
	"generator_pan": preload("res://Resouces/ItemsGenerator/generator-pan.tres")
}

func get_item(id: String):
	return items.get(id)
