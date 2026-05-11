extends Node
class_name UIEffects


static func pop(node: Node2D, strength := 1.1, duration := 0.08):

	node.scale = Vector2.ONE

	var tween = node.create_tween()

	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		node,
		"scale",
		Vector2.ONE * strength,
		duration
	)

	tween.tween_property(
		node,
		"scale",
		Vector2.ONE,
		duration * 1.5
	)
