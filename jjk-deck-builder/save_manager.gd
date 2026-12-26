extends Node
#ok so here we can think about what we need to do in here we need to define the save file as a variable and create the ability to
#write in that json file after that we also need to save that file to the comupter whenever closing the game either through the menu 
#or by the x button in the top right of the window we must aslo create the dictionary filled with all of the things we need to save
#so they can be transported into the save file uh also i need a loader that grabs the saved information from the save file and sends
#it out to the player  or what ever is asking for the info
#it is maybe good to go look at my previous save machine from annother project that i did because
const SAVE_FILE_1 := "user://DND_save_file1.json"
const default_dictionary: Dictionary = {"health":100.0, "level":1,}

func save_game(data: Dictionary) -> void:
	var save_file: FileAccess = FileAccess.open(SAVE_FILE_1, FileAccess.WRITE)
	if save_file == null:
		push_error("Error opening file")
		return
	var string_data := JSON.stringify(data)
	save_file.store_line(string_data)
	save_file.close()


func load_game()-> Dictionary:
	if FileAccess.file_exists(SAVE_FILE_1):
		var save_file := FileAccess.open(SAVE_FILE_1, FileAccess.READ)
		var Json = JSON.new()
		
		var string_data := save_file.get_line()
		if Json.parse(string_data) == OK:
			
			var data: Dictionary = Json.get_data()
			save_file.close()
			return data
		push_error("corrupted dataaaaaaa")
	return default_dictionary
	


func reset_save() -> void:
	save_game(default_dictionary)
