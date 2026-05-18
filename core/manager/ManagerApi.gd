extends Node

var api_story : ApiStory

func _ready():
	api_story = ApiStory.new()
	add_child(api_story)
