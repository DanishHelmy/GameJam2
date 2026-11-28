extends SceneTree
func _init() -> void:
	var names := ["house_a","house_b","house_c","house_d","house_e","tree_0","tree_1","tree_dead","fountain","clocktower","grave_0","grave_1","lamp","bush","crate","barrel","bench","stall","boat"]
	var tiles := ["grass_0","grass_1","grass_2","path_0","path_1","cobble","grave_ground","water_0","sand","planks"]
	var sheet := Image.create(520, 210, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("5cb85c"))
	var x := 4
	for n in names:
		var im := Image.load_from_file("res://assets/art/%s.png" % n)
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 4 if im.get_height() < 70 else 4))
		x += im.get_width() + 4
		if x > 480:
			break
	x = 4
	for n in tiles:
		var im := Image.load_from_file("res://assets/art/%s.png" % n)
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 150))
		x += 20
	sheet.resize(1560, 630, Image.INTERPOLATE_NEAREST)
	sheet.save_png("C:/Users/Asus/AppData/Local/Temp/preview_art.png")
	quit()
