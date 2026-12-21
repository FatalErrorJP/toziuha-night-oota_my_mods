extends ModData

func _init() -> void:
	var view_script = load("res://mods/custom_mod_list/mod_list_view.gd")
	var view_node = Node.new()
	view_node.name = "CustomModListNode"
	view_node.pause_mode = Node.PAUSE_MODE_PROCESS
	view_node.set_script(view_script)
	Engine.get_main_loop().root.call_deferred("add_child", view_node)
