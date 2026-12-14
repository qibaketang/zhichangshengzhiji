extends SceneTree
func _initialize():
	var file=FileAccess.open("res://docs/Godot-ThirdParty.txt",FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		file.store_line("\n"+entry.name)
		for component in entry.parts:
			file.store_line("\n".join(component.copyright))
			file.store_line("License: "+component.license)
	for item in Engine.get_license_info():
		file.store_line("\n"+item+"\n")
		file.store_line(Engine.get_license_info()[item])
	file.close()
	quit()
