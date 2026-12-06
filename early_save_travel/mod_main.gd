extends ModData

func _init() -> void:
	# _init()内で生成したノードがGCで破棄されないよう、root直下に常駐させる
	var controller_script = load("res://mods/early_save_travel/save_travel_controller.gd")
	var controller_node = Node.new()
	controller_node.name = "EarlySaveTravelNode"
	controller_node.pause_mode = Node.PAUSE_MODE_PROCESS
	controller_node.set_script(controller_script)
	print("early_save_travel settings")
	Engine.get_main_loop().root.call_deferred("add_child", controller_node)
