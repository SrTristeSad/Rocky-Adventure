extends RefCounted
# The virtual actions have their own InputMap names. Releasing a finger can
# never release a hardware key or gamepad button mapped to the original action.
const ACTIONS: Array[String] = ["left","right","up","down","jump","attack","defend","roll","grapple","interact"]

static func virtual_action(action: String) -> StringName:
	return StringName("touch_"+action)

static func install() -> void:
	for action in ACTIONS:
		var id: StringName = virtual_action(action)
		if not InputMap.has_action(id):
			InputMap.add_action(id)

static func strength(action: String) -> float:
	return maxf(Input.get_action_strength(action),Input.get_action_strength(virtual_action(action)))

static func axis(negative: String, positive: String) -> float:
	return strength(positive)-strength(negative)

static func pressed(action: String) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_pressed(virtual_action(action))

static func just_pressed(action: String) -> bool:
	return (Input.is_action_just_pressed(action) and not Input.is_action_pressed(virtual_action(action))) or (Input.is_action_just_pressed(virtual_action(action)) and not Input.is_action_pressed(action)) or (Input.is_action_just_pressed(action) and Input.is_action_just_pressed(virtual_action(action)))

static func just_released(action: String) -> bool:
	return not pressed(action) and (Input.is_action_just_released(action) or Input.is_action_just_released(virtual_action(action)))
