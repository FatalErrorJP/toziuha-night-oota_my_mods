extends ModData

func _init() -> void:
	# _init()内にコードを書いてもすぐにGCされて消されてしまうので、
	# GC対策としてroot直下にNodeをぶら下げる形で対応する
	var sorter_script = load("res://mods/sort_menus/sorter.gd")
	var sorter_node = Node.new()
	sorter_node.name = "SortMenusNode"
	sorter_node.pause_mode = Node.PAUSE_MODE_PROCESS
	sorter_node.set_script(sorter_script)
	Engine.get_main_loop().root.call_deferred("add_child", sorter_node)
