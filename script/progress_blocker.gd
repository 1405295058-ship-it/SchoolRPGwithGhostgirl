extends Node2D

@export var ID:String   #SceneName_PlaceDescription_Number
@export var enabled := false



@onready var trigger_area = $TriggerArea
@onready var collision_area =$CollisionArea

@export var warning_dialog := [
	{
		"speaker":"player",
		"text": "现在还不是走这边的时候。",
		"emotion": "normal"
	}
]

func _ready() -> void:
	add_to_group("ProgressBlocker")
	if enabled:
		active_the_blocker()
	else:
		disable_the_blocker()
func active_the_blocker() -> void:
	enabled = true
	$CollisionArea/CollisionShape2D.set_deferred("disabled", false)

func disable_the_blocker() -> void:
	enabled = false
	$CollisionArea/CollisionShape2D.set_deferred("disabled", true)


func _on_area_2d_body_entered(body: Node2D) -> void:
	if not enabled:
		return
	if body.is_in_group("player"):
		DialogBox.start_dialog([], warning_dialog)

func apply_world_change(change:Dictionary,find_object: Callable):
	if change.has("warning_dialog_change"):
		warning_dialog = change["warning_dialog_change"]
	if change.has("enable"):
		var action = change["enable"]
		if action:
			active_the_blocker()
		else:
			disable_the_blocker()
#"warning_dialog_change":[
#																	{
#																		"speaker":"player",
#																		"text": "Mike在门口，要不要去和他打个招呼？",
#																		"emotion": "normal"
#																	}
#																],
#										"enable": true
