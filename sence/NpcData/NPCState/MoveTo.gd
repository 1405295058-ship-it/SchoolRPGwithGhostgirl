extends NPCState
class_name MoveTo

var wait_target:Node2D 
var wait_distance:float
var resume_distance:float
var is_waiting:bool
var walk_speed = 500
func enter(_data:Dictionary) -> void:
	npc.navigation_agent.target_position = _data["target_position"]
	wait_target = _data.get("wait_target", null)
	wait_distance = _data.get("wait_distance", 500.0)
	resume_distance = _data.get("resume_distance", 400.0)
	npc.collision_shape.set_deferred("disabled", true)
	is_waiting = false
	
func update(_delta:float)->void:
	var agent := npc.navigation_agent

	# 等待 Navigation Map 初始化
	if NavigationServer2D.map_get_iteration_id(
		agent.get_navigation_map()
	) == 0:
		return

	# 判断是否完成寻路
	if agent.is_navigation_finished():

		npc.velocity = Vector2.ZERO

		if agent.is_target_reached():
			print("Target reached")
		else:
			print("Target unreachable")

		npc.change_npc_state(&"idle", {})
		return

	
	var next_position: Vector2 = agent.get_next_path_position()


	var direction: Vector2 = npc.global_position.direction_to(
		next_position
	)
	
	
	
	if not should_wait():
		update_moving_animation(direction)
		npc.velocity = direction * walk_speed
		npc.move_and_slide()
	else:
		var target_direction: Vector2 = npc.global_position.direction_to(
		wait_target.global_position
		)
		update_idle_animation(target_direction)
		npc.velocity = Vector2.ZERO
	
	
func exit() -> void:
	npc.velocity = Vector2.ZERO
	npc.collision_shape.set_deferred("disabled", false)
	wait_target = null
	is_waiting = false
	
func update_animation(direction:Vector2):
	if is_waiting:
		update_idle_animation(direction)
	else:
		update_moving_animation(direction)

func update_moving_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		if dir.x > 0:
			npc.play_animation("walk_right")
		else:
			npc.play_animation("walk_left")
	else:
		if dir.y > 0:
			npc.play_animation("walk_down")
		else:
			npc.play_animation("walk_up")

func update_idle_animation(dir: Vector2) -> void:
	if abs(dir.x) > abs(dir.y):
		if dir.x > 0:
			npc.play_animation("idle_right")
		else:
			npc.play_animation("idle_left")
	else:
		if dir.y > 0:
			npc.play_animation("idle_down")
		else:
			npc.play_animation("idle_up")

func should_wait():
	if not is_instance_valid(wait_target):
		is_waiting = false
		return false
	
	var current_distance:float = npc.global_position.distance_to(wait_target.global_position)

		
	if is_waiting:
		if current_distance <= resume_distance:
			is_waiting = false
	else:
		if current_distance >= wait_distance:
			is_waiting = true
		
	return is_waiting	
	
