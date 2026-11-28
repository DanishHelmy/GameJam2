extends SceneTree
## Chibi characters in the style of assets/artstyle characters.jpg: big round head, thick dark outline,
## wide hair with a lighter highlight row, dot eyes, tiny side hands, short legs with dark shoes.
## Original designs for this cast (nothing copied from the reference sheet).
## Each sheet is 64 x 96: 4 walk frames (columns) x 4 directions (rows: down, up, left, right), frames 16 x 24.
## Run: godot --headless --path . --script res://tools/make_chars.gd

const OUT := "res://assets/art/"
const INK := Color("1d1424")
const SHOE := Color("2a1f30")
const FW := 16
const FH := 24

# id: skin, hair, outfit, trousers, style flags
# hair: "short" "bob" "bun" "long" "tuft" "cap" "tall" "pigtail" "bald"
# extra: "" "glasses" "beard" "apron" "coat" "dress" "hat" "ears" "wings" "goggles" "stripes"
const CHARS := {
	"player":    {"skin": "f4cfa4", "hair": "5a3a28", "top": "d9483b", "bottom": "3f4a6a", "hairstyle": "short", "extra": "coat"},
	"clothilde": {"skin": "e9c3a2", "hair": "2b1a3a", "top": "7a4f92", "bottom": "3a2a4a", "hairstyle": "bun", "extra": "dress"},
	"cinder":    {"skin": "d98a5a", "hair": "8f3a1f", "top": "5a4a4a", "bottom": "3a3a46", "hairstyle": "tuft", "extra": "apron"},
	"fifi":      {"skin": "f4cfa4", "hair": "e86aa0", "top": "f08ab8", "bottom": "7a4a8a", "hairstyle": "pigtail", "extra": ""},
	"gigi":      {"skin": "f4cfa4", "hair": "e8c850", "top": "5aa0d0", "bottom": "3a5a8a", "hairstyle": "pigtail", "extra": ""},
	"sterling":  {"skin": "f0e6cc", "hair": "d8cfb0", "top": "3f5f9a", "bottom": "2a3a5a", "hairstyle": "short", "extra": "hat"},
	"barnaby":   {"skin": "b8825a", "hair": "6a4228", "top": "f4f0e6", "bottom": "5a4a3a", "hairstyle": "short", "extra": "apron"},
	"aris":      {"skin": "f6b8c4", "hair": "e87898", "top": "f0f0f4", "bottom": "5a6a8a", "hairstyle": "bob", "extra": "coat"},
	"omalley":   {"skin": "cc9a68", "hair": "6a4a2a", "top": "3a5a9a", "bottom": "2a3a5a", "hairstyle": "cap", "extra": "hat"},
	"fisherman": {"skin": "7ab86a", "hair": "3a6a3a", "top": "d0a030", "bottom": "4a5a6a", "hairstyle": "cap", "extra": "hat"},
}

var rng := RandomNumberGenerator.new()


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


## One 16x24 frame (already offset by ox, oy). dir: 0 down, 1 up, 2 left, 3 right. step: 0..3 walk phase.
func frame(img: Image, ox: int, oy: int, dir: int, step: int, spec: Dictionary) -> void:
	var skin := Color(spec["skin"])
	var hair := Color(spec["hair"])
	var top := Color(spec["top"])
	var bottom := Color(spec["bottom"])
	var style: String = spec["hairstyle"]
	var extra: String = spec["extra"]
	var bob := 1 if (step == 1 or step == 3) else 0           # the body dips on the passing frames
	var hy := oy + 1 + bob                                    # head top
	var side := dir >= 2
	var flip := dir == 2

	# --- legs (drawn first, behind the body)
	var lstep := 1 if step == 1 else 0
	var rstep := 1 if step == 3 else 0
	if side:
		rect(img, ox + 6, oy + 18 - lstep, 2, 4 + lstep, bottom)
		rect(img, ox + 8, oy + 18 - rstep, 2, 4 + rstep, bottom.darkened(0.15))
		rect(img, ox + 5 + (0 if not flip else 1), oy + 22 - lstep, 3, 2, SHOE)
		rect(img, ox + 8 + (0 if not flip else -1), oy + 22 - rstep, 3, 2, SHOE)
	else:
		rect(img, ox + 5, oy + 18 - lstep, 3, 4 + lstep, bottom)
		rect(img, ox + 8, oy + 18 - rstep, 3, 4 + rstep, bottom.darkened(0.12))
		rect(img, ox + 4, oy + 22 - lstep, 4, 2, SHOE)
		rect(img, ox + 8, oy + 22 - rstep, 4, 2, SHOE)

	# --- body
	var by := oy + 12 + bob
	rect(img, ox + 4, by, 8, 7, top)
	rect(img, ox + 4, by, 8, 1, top.lightened(0.18))
	rect(img, ox + 4, by + 6, 8, 1, top.darkened(0.2))
	if extra == "dress":
		rect(img, ox + 3, by + 4, 10, 4, top)
		rect(img, ox + 3, by + 7, 10, 1, top.darkened(0.25))
	if extra == "apron" and dir != 1:
		var ap := Color("f2ead8") if spec["top"] != "f4f0e6" else Color("d9a050")
		rect(img, ox + 5, by + 2, 6, 5, ap)
		rect(img, ox + 5, by + 2, 6, 1, ap.darkened(0.15))
	if extra == "coat":
		rect(img, ox + 4, by, 1, 7, top.darkened(0.25))
		rect(img, ox + 11, by, 1, 7, top.darkened(0.25))
		if dir == 0:
			rect(img, ox + 7, by + 1, 2, 5, top.lightened(0.12))

	# --- arms swing opposite the legs; tiny hands
	var sw := 1 if step == 1 else (-1 if step == 3 else 0)
	if side:
		rect(img, ox + 7 + sw, by + 1, 2, 5, top.darkened(0.12))
		rect(img, ox + 7 + sw, by + 6, 2, 1, skin)
	else:
		rect(img, ox + 2, by + 1 + sw, 2, 5, top.darkened(0.08))
		rect(img, ox + 12, by + 1 - sw, 2, 5, top.darkened(0.08))
		rect(img, ox + 2, by + 6 + sw, 2, 1, skin)
		rect(img, ox + 12, by + 6 - sw, 2, 1, skin)

	# --- head: big, round, with ears
	var hx := ox + 3
	rect(img, hx + 1, hy, 8, 1, skin)
	rect(img, hx, hy + 1, 10, 9, skin)
	rect(img, hx + 1, hy + 10, 8, 1, skin)
	if not side:
		rect(img, hx - 1, hy + 5, 1, 2, skin.darkened(0.08))           # ears
		rect(img, hx + 10, hy + 5, 1, 2, skin.darkened(0.08))
	rect(img, hx + 1, hy + 9, 8, 1, skin.darkened(0.06))                # soft jaw shade

	# --- face
	if dir == 0:
		px(img, hx + 2, hy + 6, INK)
		px(img, hx + 2, hy + 7, INK)
		px(img, hx + 7, hy + 6, INK)
		px(img, hx + 7, hy + 7, INK)
		px(img, hx + 3, hy + 8, skin.darkened(0.22))                    # blush-free soft mouth
		px(img, hx + 4, hy + 9, Color("c4605a"))
		px(img, hx + 5, hy + 9, Color("c4605a"))
		px(img, hx + 1, hy + 8, Color("f29a8a"))
		px(img, hx + 8, hy + 8, Color("f29a8a"))
	elif side:
		var ex := hx + (2 if flip else 7)
		px(img, ex, hy + 6, INK)
		px(img, ex, hy + 7, INK)
		px(img, hx + (1 if flip else 8), hy + 9, Color("c4605a"))
		rect(img, hx + (7 if flip else 0), hy + 5, 2, 3, skin.darkened(0.1))

	# --- hair
	_hair(img, hx, hy, dir, flip, hair, style)

	# --- accessories
	match extra:
		"glasses":
			if dir == 0:
				rect(img, hx + 1, hy + 5, 3, 3, INK)
				rect(img, hx + 6, hy + 5, 3, 3, INK)
				rect(img, hx + 2, hy + 6, 1, 1, Color("cdeefa"))
				rect(img, hx + 7, hy + 6, 1, 1, Color("cdeefa"))
		"hat":
			var hc := top.darkened(0.15)
			rect(img, hx, hy - 1, 10, 3, hc)
			rect(img, hx - 1, hy + 2, 12, 1, hc.darkened(0.2))
			rect(img, hx + 1, hy - 2, 8, 1, hc.lightened(0.1))


func _hair(img: Image, hx: int, hy: int, dir: int, flip: bool, hair: Color, style: String) -> void:
	var hl := hair.lightened(0.28)
	var dk := hair.darkened(0.2)
	var back := dir == 1
	# base cap of hair across the top of the head
	rect(img, hx, hy, 10, 4, hair)
	rect(img, hx + 1, hy - 1, 8, 1, hair)
	rect(img, hx + 2, hy + 1, 2, 1, hl)                                # highlight dashes like the reference
	rect(img, hx + 5, hy + 1, 2, 1, hl)
	match style:
		"short":
			rect(img, hx, hy + 4, 1, 3, hair)
			rect(img, hx + 9, hy + 4, 1, 3, hair)
			if dir == 0:
				rect(img, hx + 1, hy + 4, 8, 1, hair)
		"bob":
			rect(img, hx - 1, hy + 3, 2, 7, hair)
			rect(img, hx + 9, hy + 3, 2, 7, hair)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
		"bun":
			rect(img, hx + 3, hy - 3, 4, 3, hair)
			rect(img, hx + 4, hy - 3, 2, 1, hl)
			rect(img, hx, hy + 4, 1, 4, hair)
			rect(img, hx + 9, hy + 4, 1, 4, hair)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
		"long":
			rect(img, hx - 1, hy + 3, 2, 12, hair)
			rect(img, hx + 9, hy + 3, 2, 12, hair)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
		"pigtail":
			rect(img, hx - 2, hy + 3, 3, 9, hair)
			rect(img, hx + 9, hy + 3, 3, 9, hair)
			rect(img, hx - 2, hy + 4, 3, 1, hl)
			rect(img, hx + 9, hy + 4, 3, 1, hl)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
			px(img, hx - 1, hy + 2, Color("ff4a7a"))
			px(img, hx + 10, hy + 2, Color("ff4a7a"))
		"tuft":
			rect(img, hx + 2, hy - 3, 6, 3, hair)
			rect(img, hx + 3, hy - 4, 3, 1, hair)
			rect(img, hx, hy + 4, 1, 2, hair)
			rect(img, hx + 9, hy + 4, 1, 2, hair)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
		"cap":
			rect(img, hx, hy + 4, 1, 2, hair)
			rect(img, hx + 9, hy + 4, 1, 2, hair)
		"tall":
			rect(img, hx + 1, hy - 3, 8, 3, hair)
			rect(img, hx + 1, hy + 4, 8, 1, hair)
		"bald":
			rect(img, hx, hy, 10, 3, hair.lerp(Color("f4cfa4"), 0.8))
	if back:
		rect(img, hx, hy + 4, 10, 5, hair)                              # seen from behind: all hair
		rect(img, hx + 2, hy + 6, 2, 1, dk)


## Thick dark outline, 1px, around the whole silhouette of one frame.
func outline_frame(img: Image, ox: int, oy: int) -> void:
	var marks: Array = []
	for y in FH:
		for x in FW:
			if img.get_pixel(ox + x, oy + y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < FW and ny < FH and img.get_pixel(ox + nx, oy + ny).a > 0.0 and img.get_pixel(ox + nx, oy + ny) != INK:
						marks.append(Vector2i(ox + x, oy + y))
						break
	for m in marks:
		img.set_pixelv(m, INK)


func make(id: String, spec: Dictionary) -> void:
	var sheet := Image.create(FW * 4, FH * 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	for dir in 4:
		for step in 4:
			frame(sheet, step * FW, dir * FH, dir, step, spec)
	for dir in 4:
		for step in 4:
			outline_frame(sheet, step * FW, dir * FH)
	sheet.save_png(OUT + "kid_" + id + ".png")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id in CHARS:
		make(id, CHARS[id])
	print("characters done: ", CHARS.size())
	quit()
