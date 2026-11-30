extends CanvasLayer



var next_player_step = ""
var dialog_list = []
var options = []
var dialogs = []
var current = 0
var next_state = ""
var is_talking_status := true

var known_speakers: Dictionary = {
"Mom":true	
}

var pending_name_reveal:String = ""

@export_file("*.json") var character_face_database_path = ""
var character_face_database ={}

@onready var content = $Content
@onready var head = $Content/head
@onready var NextI = $Content/Nextindicator

var interval = 0.5
var tween: Tween

var is_in_dialog = false
var just_closed = false

var player_name = ""

@onready var character_name_label = $Content/NameText

func _ready():
	load_face_database_from_json()
	$Content/Options/option1.pressed.connect(func(): _on_option_pressed(0))
	$Content/Options/option2.pressed.connect(func(): _on_option_pressed(1))
	$Content/Options/option3.pressed.connect(func(): _on_option_pressed(2))
	hide_DialogBox()
	hide_options()
	hide_naming()
	
	
func _process(_delta):
	if content.visible and is_talking_status == true:
		player_input()
	

func player_input():
	if Input.is_action_just_pressed("Interaction") or Input.is_action_just_pressed("left_click") :
		AudioManager.play_sfx("dialog_click")
		if tween and tween.is_running():
			tween.kill()
			$Content/dialog.visible_ratio = 1
			NextI.show()
			
		
		
		elif current +1 < dialogs.size():
			apply_pending_name_reveal()
			current += 1
			process_dialog(current)
			
		else: 
			match next_player_step:
				"options":
					show_options()
				"naming":
					player_naming_show()
				"end":
					await close_dialog()



	
func hide_DialogBox():
	$Content.hide()

func start_dialog(current_dialog_list:Array,default_dialog:Array,start_state:="start"):
	next_player_step = ""
	$Content.hide()
	$AnimationPlayer.play("dialog_show_cg")
	$AnimationPlayer.seek(0.0,true)
	$Content.show()
	
	SystemManager.request_pause("Start_dialog")
	is_in_dialog = true
	current = 0
	if current_dialog_list.is_empty():
		dialogs = default_dialog
		process_dialog(current)
		next_player_step = "end"
	else:
		dialog_list = current_dialog_list
		
		for state in dialog_list:
			if state["talk_state"] == start_state:
				dialogs = state["dialog"]#这里是判断下一个交互是取名字吗 还是干嘛
				options = []
				if state.has("options"):
					options = state["options"]
					next_player_step = "options"
				elif state.has("naming"):
					next_player_step = "naming"
					next_state = state["naming"]["next"]
				elif state.has("end"):
					next_player_step = "end"
				else:
					print("你的对话数据option那一栏的状态是不是打错了boy")
				
			
				
				process_dialog(current)
	current = 0


			
			
			
func process_dialog(index):
	if dialogs == null or dialogs.is_empty():
		push_error("dialogs为空")
		return
	
	if index >= dialogs.size():
		push_error("index超出dialogs范围: " + str(index))
		return
	
	if dialogs[index] == null:
		push_error("dialogs[" + str(index) + "] 是null")
		return

	
	pending_name_reveal = dialogs[index].get("reveal_name", "")
	 
	
	var dialog_text = dialogs[index]["text"]	
		
	dialog_text = dialog_text.replace("{player}", player_name)	
		
	$Content/dialog.text = dialog_text
	var emotion = dialogs[index]["emotion"]
	var speaker = dialogs[index]["speaker"]
	
	update_speaker_name(speaker)
	
	if not character_face_database.has(speaker):
		push_error("头像数据库没有这个角色: " + speaker)
		return

	if not character_face_database[speaker].has(emotion):
		push_error("角色 " + speaker + " 没有这个表情: " + emotion)
		return
	var head_texture_path = character_face_database[speaker][emotion] 
	head.texture = load(head_texture_path)
	$Content/dialog.visible_ratio = 0
	NextI.hide()
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property($Content/dialog, "visible_ratio", 1.0, 0.5)
	await tween.finished
	NextI.show()
					

			
func close_dialog():
	
	hide_DialogBox()
	hide_options()
	is_in_dialog = false

	SystemManager.release_pause("Start_dialog")

	just_closed = true
	await get_tree().create_timer(0.15, true, false, true).timeout
	just_closed = false
	EventBus.on_dialog_finished.emit()

	
func hide_naming():
	is_talking_status = true
	$Content/Naming.hide()
func player_naming_show():
	is_talking_status = false
	$Content/Naming.show()
	$Content/dialog.text = ""
	$Content/NameText.text = ""
	$Content/Naming/Warning.text = ""
	$Content/Naming/LineEdit.text = ""		
	$Content/Nextindicator.hide()
	
#这是角色选项
func show_options():
	is_talking_status = false
	$Content/dialog.text = ""
	$Content/NameText.text = ""
	if options.is_empty() :
		return
	$Content.text = ""
	$Content/Options.show()
	$Content/Options/option1.hide()
	$Content/Options/option2.hide()
	$Content/Options/option3.hide()
	var index = 0
	var player_face_path = character_face_database["player"]["normal"]
	$Content/head.texture = load(player_face_path)
	for i in options:
		if index == 0:
			$Content/Options/option1.show()
			$Content/Options/option1.text = i["text"]
		if index == 1:
			$Content/Options/option2.show()
			$Content/Options/option2.text = i["text"]
		if index == 2:
			$Content/Options/option3.show()
			$Content/Options/option3.text = i["text"]
		index += 1
	
func _on_option_pressed(index:int):
	if options.is_empty() :
		return
	hide_options()
	next_state = options[index]["next"]
	current = 0
	go_to_next_state()

func hide_options():
	$Content/Options.hide()	
	is_talking_status = true
func go_to_next_state():
	for state in dialog_list:
		if state["talk_state"] == next_state:
			dialogs = state["dialog"]
			options = []
			next_player_step = ""
			if state.has("options"):
				options = state["options"]
				next_player_step = "options"
			elif state.has("naming"):
				next_player_step = "naming"
				next_state = state["naming"]["next"]
			elif state.has("end"):
				next_player_step = "end"
			else:
				print("你的对话数据option那一栏的状态是不是打错了boy")
			await process_dialog(current)
			break	




func _on_sure_button_pressed() -> void:
	var player_name_check = $Content/Naming/LineEdit.text
	if player_name_check.strip_edges().length() == 0:
		$Content/Naming/Warning.text = "不是哥们儿 你没名字吗？"
	elif player_name_check.length() >10 :
		$Content/Naming/Warning.text = "不是哥们儿 你名字太长了吧"
	else:
		player_name = player_name_check.strip_edges()
		known_speakers["player"] = true
		current = 0
		hide_naming()
		
		
		go_to_next_state()
		is_talking_status = true
		

func load_face_database_from_json():
	if character_face_database_path == "":
		return
	
	var data = FileAccess.get_file_as_string(character_face_database_path)
	var parsed_data = JSON.parse_string(data)
	if parsed_data:
		character_face_database = parsed_data
	else:
		print("fail to parsed",character_face_database_path)

func update_speaker_name(speaker: String) -> void:
	if not character_face_database.has(speaker):
		character_name_label.text = "???:"
		return
	
	if not known_speakers.has(speaker):
		if speaker == "player":
			character_name_label.text = "我" + ":"
			return
		character_name_label.text = "???:"
		return
	
	if speaker == "player":
		character_name_label.text = player_name + ":"
		return

	var display_name: String = character_face_database[speaker].get(
		"display_name",
		speaker
	) + ":"

	if known_speakers.has(speaker):
		character_name_label.text = display_name
	
func apply_pending_name_reveal() -> void:
	if pending_name_reveal.is_empty():
		return

	known_speakers[pending_name_reveal] = true
	pending_name_reveal = ""

func get_save_data():
	return {
		"player_name":player_name,
		"known_speakers":known_speakers.duplicate(true)
	}

func load_save_data(save_data:Dictionary):
	var dialog_box_data = save_data.get("dialog_box",null)
	if dialog_box_data == null:
		return
	player_name = dialog_box_data["player_name"]
	known_speakers = dialog_box_data["known_speakers"].duplicate(true)
	pass
