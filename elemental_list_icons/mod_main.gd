extends ModData

func _init() -> void:
	# _init()内にコードを書いてもすぐにGCされて消されてしまうので、
	# GC対策としてroot直下にNodeをぶら下げる形で対応する
	var icons_script = load("res://mods/elemental_list_icons/elemental_list_icons.gd")
	var icons_node = Node.new()
	icons_node.name = "ElementalListIconsNode"
	icons_node.pause_mode = Node.PAUSE_MODE_PROCESS
	icons_node.set_script(icons_script)
	Engine.get_main_loop().root.call_deferred("add_child", icons_node)
