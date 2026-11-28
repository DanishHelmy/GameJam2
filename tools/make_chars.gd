extends SceneTree
## Generates original chibi pixel characters. Each sheet is 64x72:
## 4 columns (walk frames) x 3 rows (down, up, side-facing-right), frames 16x24.
## Run: godot --headless --path . --script res://tools/make_chars.gd

const OUT := "res://assets/art/"
const OUTLINE := Color("3b2a3f")

# id: skin, hair, outfit, kind (species feature), hat (""/"cap"/"fez"/"hood"/"top")
const CHARS := {
	"player": ["f2c9a0", "5a3a2a", "d9483b", "human", "cap"],
	"barnaby": ["b07a4a", "7a4f2a", "f4f0e6", "bear", ""],
	"clothilde": ["8a5aa8", "2f1f3f", "6a3a8a", "spider", ""],
	"gideon": ["c8c8d8", "8f8fa8", "8f6a3a", "owl", ""],
	"sterling": ["f0ead8", "d8d0b8", "3f5f8f", "goat", "top"],
	"omalley": ["c89a6a", "8a5f35", "3a5a9a", "hound", "cap"],
	"bart": ["9a7a6a", "6a5040", "5a6f4a", "walrus", ""],
	"cinder": ["e8743a", "b8431f", "4a3a3a", "human", ""],
	"aris": ["f4a8b8", "e07890", "f0f0f0", "axolotl", ""],
	"fifi": ["f2c9a0", "e86aa0", "e86aa0", "human", ""],
	"gigi": ["f2c9a0", "f0d060", "5aa0d0", "human", ""],
	"gable": ["6aa860", "4a7a45", "8a6a4a", "tortoise", ""],
	"barnaby_jr": ["b07a4a", "7a4f2a", "e8c040", "bear", ""],
	"nico": ["e88a3a", "c8601f", "4a8a5a", "fox", ""],
	"grimsby": ["4a4a5a", "2a2a3a", "6a4a8a", "vulture", ""],
	"fisherman": ["5aa86a", "3a8a4a", "d0a030", "frog", "hood"],
}

var rng := RandomNumberGenerator.new()


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


func outline_frame(img: Image, ox: int, oy: int) -> void:
	var marks: Array = []
	for y in 24:
		for x in 16:
			if img.get_pixel(ox + x, oy + y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < 16 and ny < 24 and img.get_pixel(ox + nx, oy + ny).a > 0.0 and img.get_pixel(ox + nx, oy + ny) != OUTLINE:
						marks.append(Vector2i(ox + x, oy + y))
						break
	for m in marks:
		img.set_pixelv(m, OUTLINE)


func frame(img: Image, ox: int, oy: int, dir: int, step: int, spec: Array) -> void:
	var skin := Color(spec[0])
	var hair := Color(spec[1])
	var cloth := Color(spec[2])
	var kind: String = spec[3]
	var hat: String = spec[4]
	var bob := 1 if step == 1 or step == 3 else 0
	var y0 := oy + bob
	var side := dir == 2
	# Legs: alternate lift for the walk cycle.
	var lf := 1 if step == 1 else 0
	var rf := 1 if step == 3 else 0
	var pants := Color("3f4a6a")
	if side:
		rect(img, ox + 6, oy + 19 - lf, 2, 4 + lf, pants)
		rect(img, ox + 8, oy + 19 - rf, 2, 4 + rf, pants.darkened(0.15))
		rect(img, ox + 6, oy + 22, 2, 1, Color("2a2030"))
		rect(img, ox + 8, oy + 22, 2, 1, Color("2a2030"))
	else:
		rect(img, ox + 5, oy + 19 - lf, 3, 4 + lf, pants)
		rect(img, ox + 8, oy + 19 - rf, 3, 4 + rf, pants.darkened(0.15))
		rect(img, ox + 5, oy + 22, 3, 1, Color("2a2030"))
		rect(img, ox + 8, oy + 22, 3, 1, Color("2a2030"))
	# Torso and arms.
	var bx := 5 if not side else 5
	var bw := 6 if not side else 6
	rect(img, ox + bx, y0 + 11, bw, 8, cloth)
	rect(img, ox + bx, y0 + 11, bw, 1, cloth.lightened(0.2))
	rect(img, ox + bx, y0 + 17, bw, 1, cloth.darkened(0.2))
	if not side:
		var swing := 1 if step == 1 else (-1 if step == 3 else 0)
		rect(img, ox + 3, y0 + 12 + swing, 2, 5, cloth.darkened(0.1))
		rect(img, ox + 11, y0 + 12 - swing, 2, 5, cloth.darkened(0.1))
		rect(img, ox + 3, y0 + 17 + swing, 2, 1, skin)
		rect(img, ox + 11, y0 + 17 - swing, 2, 1, skin)
	else:
		var sw := 1 if step == 1 else (-1 if step == 3 else 0)
		rect(img, ox + 7 + sw, y0 + 12, 2, 5, cloth.darkened(0.15))
		rect(img, ox + 7 + sw, y0 + 17, 2, 1, skin)
	# Head.
	var hx := 4 if not side else 4
	rect(img, ox + hx, y0 + 3, 8, 8, skin)
	rect(img, ox + hx + 1, y0 + 2, 6, 1, skin)
	if dir == 0:       # facing the viewer
		rect(img, ox + 4, y0 + 2, 8, 3, hair)
		rect(img, ox + 4, y0 + 5, 1, 2, hair)
		rect(img, ox + 11, y0 + 5, 1, 2, hair)
		px(img, ox + 6, y0 + 7, Color("2a2030"))
		px(img, ox + 9, y0 + 7, Color("2a2030"))
		px(img, ox + 7, y0 + 9, skin.darkened(0.25))
		px(img, ox + 8, y0 + 9, skin.darkened(0.25))
	elif dir == 1:     # back of the head
		rect(img, ox + 4, y0 + 2, 8, 8, hair)
	else:              # side, facing right
		rect(img, ox + 4, y0 + 2, 6, 4, hair)
		rect(img, ox + 4, y0 + 5, 3, 4, hair)
		px(img, ox + 9, y0 + 7, Color("2a2030"))
	_kind(img, ox, y0, dir, kind, skin, hair)
	_hat(img, ox, y0, dir, hat, cloth)


func _kind(img: Image, ox: int, y0: int, dir: int, kind: String, skin: Color, hair: Color) -> void:
	var ear := skin.darkened(0.12)
	match kind:
		"bear":
			rect(img, ox + 3, y0 + 1, 3, 3, skin)
			rect(img, ox + 10, y0 + 1, 3, 3, skin)
			rect(img, ox + 4, y0 + 2, 1, 1, ear)
			rect(img, ox + 11, y0 + 2, 1, 1, ear)
		"hound":
			rect(img, ox + 2, y0 + 3, 2, 6, ear)
			rect(img, ox + 12, y0 + 3, 2, 6, ear)
		"fox":
			rect(img, ox + 4, y0 - 1, 2, 3, skin)
			rect(img, ox + 10, y0 - 1, 2, 3, skin)
			px(img, ox + 4, y0 - 1, Color("fff4e0"))
			px(img, ox + 11, y0 - 1, Color("fff4e0"))
		"goat":
			rect(img, ox + 3, y0 + 0, 1, 3, Color("d8c8a0"))
			rect(img, ox + 12, y0 + 0, 1, 3, Color("d8c8a0"))
			rect(img, ox + 7, y0 + 10, 2, 2, Color("d8d0b8"))
		"owl":
			rect(img, ox + 4, y0 + 0, 2, 3, hair)
			rect(img, ox + 10, y0 + 0, 2, 3, hair)
			if dir == 0:
				px(img, ox + 8, y0 + 8, Color("f4b83a"))
				rect(img, ox + 5, y0 + 6, 2, 2, Color("fff4c0"))
				rect(img, ox + 9, y0 + 6, 2, 2, Color("fff4c0"))
				px(img, ox + 6, y0 + 7, Color("2a2030"))
				px(img, ox + 10, y0 + 7, Color("2a2030"))
		"walrus":
			if dir == 0:
				px(img, ox + 6, y0 + 10, Color("fff4e0"))
				px(img, ox + 9, y0 + 10, Color("fff4e0"))
				px(img, ox + 6, y0 + 11, Color("fff4e0"))
				px(img, ox + 9, y0 + 11, Color("fff4e0"))
		"axolotl":
			for s in [-1, 1]:
				var gx: int = 2 if s < 0 else 12
				rect(img, ox + gx, y0 + 3, 2, 1, Color("ff7aa8"))
				rect(img, ox + gx - (1 if s < 0 else -1), y0 + 5, 2, 1, Color("ff7aa8"))
				rect(img, ox + gx, y0 + 7, 2, 1, Color("ff7aa8"))
		"spider":
			if dir == 0:
				px(img, ox + 5, y0 + 5, Color("ff4a6a"))
				px(img, ox + 10, y0 + 5, Color("ff4a6a"))
			rect(img, ox + 2, y0 + 14, 2, 1, hair)
			rect(img, ox + 12, y0 + 14, 2, 1, hair)
		"tortoise":
			rect(img, ox + 4, y0 + 11, 8, 6, Color("5a7a3a")) if dir == 1 else null
		"vulture":
			rect(img, ox + 5, y0 + 2, 6, 2, skin.lightened(0.3))
			if dir == 0:
				px(img, ox + 8, y0 + 9, Color("e8b83a"))
				px(img, ox + 8, y0 + 10, Color("e8b83a"))
			rect(img, ox + 4, y0 + 11, 8, 1, Color("f0f0f0"))
		"frog":
			rect(img, ox + 4, y0 + 1, 3, 3, skin)
			rect(img, ox + 9, y0 + 1, 3, 3, skin)
			px(img, ox + 5, y0 + 2, Color("2a2030"))
			px(img, ox + 10, y0 + 2, Color("2a2030"))


func _hat(img: Image, ox: int, y0: int, dir: int, hat: String, cloth: Color) -> void:
	match hat:
		"cap":
			rect(img, ox + 4, y0 + 1, 8, 3, cloth.darkened(0.1))
			rect(img, ox + 3, y0 + 3, 10, 1, cloth.darkened(0.25))
		"top":
			rect(img, ox + 5, y0 - 3, 6, 5, Color("2a2a3a"))
			rect(img, ox + 3, y0 + 2, 10, 1, Color("2a2a3a"))
		"hood":
			rect(img, ox + 3, y0 + 1, 10, 4, cloth.darkened(0.15))
			rect(img, ox + 3, y0 + 5, 1, 4, cloth.darkened(0.15))
			rect(img, ox + 12, y0 + 5, 1, 4, cloth.darkened(0.15))


func make(id: String, spec: Array) -> void:
	var sheet := Image.create(64, 72, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	for dir in 3:
		for step in 4:
			frame(sheet, step * 16, dir * 24, dir, step, spec)
	for dir in 3:
		for step in 4:
			outline_frame(sheet, step * 16, dir * 24)
	sheet.save_png(OUT + "char_" + id + ".png")


## Sidekick dog: 4 frames of 22x14 (sit, stand, walk a, walk b), facing right.
func make_dog() -> void:
	var sheet := Image.create(88, 14, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	var fur := Color("c8884a")
	var dark := Color("96602f")
	for f in 4:
		var ox := f * 22
		var sit := f == 0
		rect(sheet, ox + 5, 4 if not sit else 6, 11, 5 if not sit else 6, fur)          # body
		rect(sheet, ox + 14, 1 if not sit else 2, 6, 5, fur)                             # head
		rect(sheet, ox + 19, 3 if not sit else 4, 2, 2, dark)                            # snout
		rect(sheet, ox + 15, 0 if not sit else 1, 2, 2, dark)                            # ear
		px(sheet, ox + 17, 2 if not sit else 3, Color("2a2030"))                         # eye
		rect(sheet, ox + 3, 3 + (0 if f != 3 else 1), 3, 2, dark)                        # tail
		var l1 := 1 if f == 2 else 0
		var l2 := 1 if f == 3 else 0
		rect(sheet, ox + 6 + l1, 9, 2, 4 - (0 if not sit else 1), dark)
		rect(sheet, ox + 13 - l2, 9, 2, 4 - (0 if not sit else 1), dark)
	for f in 4:
		var marks: Array = []
		for y in 14:
			for x in 22:
				if sheet.get_pixel(f * 22 + x, y).a == 0.0:
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nx: int = x + d.x
						var ny: int = y + d.y
						if nx >= 0 and ny >= 0 and nx < 22 and ny < 14 and sheet.get_pixel(f * 22 + nx, ny).a > 0.0 and sheet.get_pixel(f * 22 + nx, ny) != OUTLINE:
							marks.append(Vector2i(f * 22 + x, y))
							break
		for m in marks:
			sheet.set_pixelv(m, OUTLINE)
	sheet.save_png(OUT + "dog.png")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id in CHARS:
		make(id, CHARS[id])
	make_dog()
	print("chars done")
	quit()
