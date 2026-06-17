extends Node
# autoload de ManagerApi

var api_story : ApiStory
var api_core : ApiCore
var api_auth : ApiAuth

func _ready():
	api_story = ApiStory.new()
	add_child(api_story)
	
	api_core = ApiCore.new()
	add_child(api_core)
	
	api_auth = ApiAuth.new()
	add_child(api_auth)
