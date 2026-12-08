#重构后的gamestatemanager
extends Node



const WORLD_STATE_PATH:="res://QuestResources/WorldStateControl/WorldStateFile.json"
const EVENT_STATE_PATH:="res://QuestResources/WorldStateControl/EventStateFile.json"
const DEFAULT_OBJECT_SCHEDULE_PATH:="res://QuestResources/WorldStateControl/DefaultObjectScheduleFile.json"

var cg_played_once = {}
#要移动

var current_changed_record:Dictionary 

#"morning",
#	"lunch_time",
#	"dinner_time",
#	"night_time"
var default_object_schedule := {}
var event_state := {}
var world_state := {}

#初始化模块
var schedule_resolver = ScheduleResolver.new()
var quest_world_resolver = QuestWorldResolver.new()
var record_operator = RecordOperator.new()
var scene_applyer = SceneApplyer.new()

var is_playing_cg := false
func _ready() -> void:
	default_object_schedule  = read_json_file(DEFAULT_OBJECT_SCHEDULE_PATH)
	event_state = read_json_file(EVENT_STATE_PATH)
	world_state = read_json_file(WORLD_STATE_PATH)
	
	EventBus.a_quest_state_finished.connect(on_new_quest_state_entered)
	EventBus.time_context_changed.connect(on_time_changed)
	EventBus.scene_changed.connect(on_scene_changed)
	EventBus.unlocked_quest_world_should_apply.connect(on_quest_unlocked)
	EventBus.a_quest_finished.connect(on_quest_finished)
	EventBus.start_play_cg.connect(on_cg_start_play)
	EventBus.end_play_cg.connect(on_cg_stop_play)
#======================================================================================
func on_scene_changed():
	set_up_scene()
	
func on_time_changed(_current_week_period:String,_current_day_period:String):
	set_up_scene()

func on_quest_finished(quest_name:String):
	record_operator. clear_temporary_changes(quest_name, "quest")
	set_up_scene()

func on_quest_unlocked(quest_name: String) -> void:
	print("解锁任务：", quest_name)
	on_new_quest_state_entered(quest_name, "unactive")

func on_new_quest_state_entered(quest_name, quest_state):
	record_operator. clear_temporary_changes(quest_name, "state")
	
	var scene_id = get_tree().current_scene.scene_id
	var quest_world_change = quest_world_resolver.on_quest_stage_entered(quest_name, quest_state)
	
	print("进入阶段：", quest_name, "/", quest_state, " 解析结果：", quest_world_change)
	
	record_operator.write_record(quest_world_change, quest_name)
	record_operator.register_event(quest_world_change)
	
	var record_changes = record_operator.resolve_record(scene_id, TimeManager.current_week_period, TimeManager.current_day_period)
	var action_apply = record_operator.apply_event(scene_id, TimeManager.current_week_period, TimeManager.current_day_period)
	
	var changes = record_changes + action_apply 
	
	
	scene_applyer.apply_change(changes, get_tree().current_scene)

func on_cg_start_play():
	is_playing_cg = true
func on_cg_stop_play(_anim_name):
	is_playing_cg = false
	
#======================================================================================

func set_up_scene():
	if not can_refresh_scene():
		return
	refresh_scene_state()
	
func set_up_modules():
	schedule_resolver.set_up_resolver(default_object_schedule)
	quest_world_resolver.set_up_resolver(world_state, event_state)
	record_operator.set_up_operator(current_changed_record)

func refresh_scene_state():
	
	var scene_id = get_tree().current_scene.scene_id
	
	var schedule_change = schedule_resolver.resolve_schedule(scene_id, TimeManager.current_week_period, TimeManager.current_day_period)
	
	var record_changes = record_operator.resolve_record(scene_id, TimeManager.current_week_period, TimeManager.current_day_period)
	var action_apply = record_operator.apply_event(scene_id, TimeManager.current_week_period, TimeManager.current_day_period)
	
	var changes = record_changes + action_apply 
	
	print("changes:",changes)
	
	scene_applyer.apply_change(schedule_change, get_tree().current_scene)
	scene_applyer.apply_change(changes, get_tree().current_scene)
	
	
func load_save_data(save_data):
	var gamestate_manager_data = save_data["gamestate_manager"]
	
	current_changed_record = gamestate_manager_data.get("current_changed_record",{})
	print("current changed record",current_changed_record)
	cg_played_once = gamestate_manager_data.get("cg_played_once",{})
	
	set_up_modules()
	
func get_save_data()-> Dictionary:
	return {
		"current_changed_record": current_changed_record.duplicate(true),
		"cg_played_once": cg_played_once.duplicate(true)
	}	

func can_refresh_scene()->bool:
	if is_playing_cg:
		return false
	
	return true

func read_json_file(file_path: String) -> Dictionary:
	# 1. 检查文件是否存在。
	if not FileAccess.file_exists(file_path):
		push_error("文件不存在：" + file_path)
		return {}

	# 2. 以只读方式打开文件。
	var file := FileAccess.open(file_path, FileAccess.READ)

	if file == null:
		push_error(
			"无法打开文件：%s，错误码：%s"
			% [file_path, FileAccess.get_open_error()]
		)
		return {}

	# 3. 读取整个文件的文字。
	var text := file.get_as_text()

	# 4. 读取完毕，关闭文件。
	file.close()

	# 5. 把 JSON 文字解析成数据。
	var json := JSON.new()
	var error := json.parse(text)

	if error != OK:
		push_error(
			"JSON 解析失败，第 %d 行：%s"
			% [json.get_error_line(), json.get_error_message()]
		)
		return {}

	# 6. 检查最外层是不是字典。
	if not json.data is Dictionary:
		push_error("JSON 最外层必须是字典：" + file_path)
		return {}

	# 7. 返回解析后的字典。
	return json.data
