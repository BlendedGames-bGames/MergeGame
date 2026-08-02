extends Resource
class_name RewardConfig

@export var rewards : Array[RewardConfigItem]

func get_reward(chapter: int, scene: int) -> RewardConfigItem:
	if chapter == null or scene == null:
		return null
	
	for reward in rewards:
		if reward.chapter == chapter and reward.scene == scene:
			return reward
	return null
