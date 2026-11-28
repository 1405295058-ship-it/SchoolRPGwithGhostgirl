extends Control


@onready var new_game_button = $VBoxContainer/NewGame

@onready var continue_button = $VBoxContainer/Continue

func _on_new_game_pressed() -> void:
	AudioManager.play_sfx("Start_game")
	print("按下按钮咯")
	SaveManager.start_new_game()
	


func _on_continue_pressed() -> void:
	AudioManager.play_sfx("Start_game")
	print("加载游戏哈哈哈")
	var slot_id = SaveManager.get_latest_slot_name()
	SaveManager.load_game(slot_id)
	
	
	
