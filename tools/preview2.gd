extends SceneTree
func _init() -> void:
	var ids := ["player","barnaby","clothilde","gideon","sterling","omalley","bart","cinder","aris","fifi","gigi","gable","barnaby_jr","nico","grimsby","fisherman"]
	var sheet := Image.create(16 * 16 + 40, 24 * 2 + 30, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("5cb85c"))
	for i in ids.size():
		var im := Image.load_from_file("res://assets/art/char_%s.png" % ids[i])
		sheet.blend_rect(im, Rect2i(0, 0, 16, 24), Vector2i(4 + i * 17, 4))
		sheet.blend_rect(im, Rect2i(16, 48, 16, 24), Vector2i(4 + i * 17, 32))
	var dog := Image.load_from_file("res://assets/art/dog.png")
	sheet.blend_rect(dog, Rect2i(0, 0, 88, 14), Vector2i(4, 60))
	sheet.resize(sheet.get_width() * 5, sheet.get_height() * 5, Image.INTERPOLATE_NEAREST)
	sheet.save_png("C:/Users/Asus/AppData/Local/Temp/preview_chars.png")
	quit()
