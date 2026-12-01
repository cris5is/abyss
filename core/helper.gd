extends Node

func load_scene(scene_path:String):
	ResourceLoader.load_threaded_request(scene_path)
	
	var progress = []
	while true:
		var status = ResourceLoader.load_threaded_get_status(scene_path, progress)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(scene_path))
			break
		elif status == ResourceLoader.THREAD_LOAD_FAILED:
			print("Error trans to {scene_path}")
			break
		await get_tree().process_frame
