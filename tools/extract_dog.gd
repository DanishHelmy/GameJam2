extends SceneTree
## Cleans assets/dog.jpg into a true pixel sprite. The picture is a 40x40 pixel grid (18.4 source px per
## block). We sample each block's centre, drop the white background, snap colours to a small palette
## (removes JPEG noise) and crop to the sprite. Output: assets/art/dog_sit.png (native size, faces left).
## Run: godot --headless --path . --script res://tools/extract_dog.gd

const SRC := "res://assets/dog.jpg"
const OUT := "res://assets/art/dog_sit.png"
const GRID := 40

# Palette used by every dog frame (tools/make_dog.gd uses the same letters).
const PAL := {
	"K": Color("120c14"),   # outline
	"D": Color("7a4a30"),   # dark brown
	"B": Color("b07a48"),   # light brown
	"O": Color("e8a848"),   # orange highlight
	"C": Color("f6f2d8"),   # cream (light)
	"S": Color("c8c8b0"),   # cream shade
	"G": Color("5a6068"),   # grey ear patch
	"H": Color("8a9088"),   # light grey
}


func is_bg(c: Color) -> bool:
	return c.r > 0.88 and c.g > 0.88 and c.b > 0.88 and absf(c.r - c.b) < 0.1


func nearest(c: Color) -> String:
	var best := "K"
	var bd := 1e9
	for k in PAL:
		var p: Color = PAL[k]
		var d := (c.r - p.r) * (c.r - p.r) + (c.g - p.g) * (c.g - p.g) + (c.b - p.b) * (c.b - p.b)
		if d < bd:
			bd = d
			best = k
	return best


func _init() -> void:
	var img := Image.load_from_file(SRC)
	var w := img.get_width()
	var h := img.get_height()
	var bs := float(w) / GRID
	var cells := {}
	var x0 := GRID
	var y0 := GRID
	var x1 := 0
	var y1 := 0
	for gy in GRID:
		for gx in GRID:
			if gx == 0 and gy >= GRID - 3:                  # the tiny icon in the image's bottom-left corner
				continue
			var cx := (gx + 0.5) * bs
			var cy := (gy + 0.5) * bs
			var r := 0.0
			var g := 0.0
			var b := 0.0
			var n := 0
			var bg := 0
			for yy in range(int(cy - bs * 0.2), int(cy + bs * 0.2) + 1):
				for xx in range(int(cx - bs * 0.2), int(cx + bs * 0.2) + 1):
					var c := img.get_pixel(clampi(xx, 0, w - 1), clampi(yy, 0, h - 1))
					if is_bg(c):
						bg += 1
					r += c.r
					g += c.g
					b += c.b
					n += 1
			if bg > n / 2:
				continue
			var key := nearest(Color(r / n, g / n, b / n))
			cells[Vector2i(gx, gy)] = key
			x0 = mini(x0, gx)
			y0 = mini(y0, gy)
			x1 = maxi(x1, gx)
			y1 = maxi(y1, gy)
	var cw := x1 - x0 + 1
	var ch := y1 - y0 + 1
	print("sprite grid ", cw, "x", ch, " (cropped from the ", GRID, "x", GRID, " picture)")
	var out := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var ascii := ""
	for y in ch:
		var row := ""
		for x in cw:
			var key: String = cells.get(Vector2i(x + x0, y + y0), ".")
			row += key
			if key != ".":
				out.set_pixel(x, y, PAL[key])
		ascii += row + "\n"
	out.save_png(OUT)
	print(ascii)
	var big := out.duplicate()
	big.resize(cw * 16, ch * 16, Image.INTERPOLATE_NEAREST)
	big.save_png("C:/Users/Asus/AppData/Local/Temp/dog_sit_big.png")
	quit()
