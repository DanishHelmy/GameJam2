extends RefCounted
## Draws the dog from assets/art/dog_sheet.png (see tools/make_dog.gd). The sheet faces LEFT.
## Frames: 0 sit | 1 stand | 2-5 walk | 6-9 rummage | 10-11 run | 12-13 tail wag.

const SHEET := "res://assets/art/dog_sheet.png"
const FW := 40
const FH := 32
const COLS := 7

static var tex: Texture2D = null

enum Pose { SIT, STAND, WALK, RUMMAGE, RUN, WAG }


static func _sheet() -> Texture2D:
	if tex == null:
		tex = load(SHEET)
	return tex


## Frame index for a pose at time t (seconds).
static func frame_for(pose: int, t: float) -> int:
	match pose:
		Pose.SIT: return 0
		Pose.STAND: return 1
		Pose.WALK: return 2 + int(t * 9.0) % 4
		Pose.RUMMAGE: return 6 + int(t * 5.0) % 4
		Pose.RUN: return 10 + int(t * 14.0) % 2
		Pose.WAG: return 12 + int(t * 4.0) % 2
	return 1


## Draw with the feet at `feet`. face_right flips the (left-facing) art. scale = screen pixels per art pixel.
static func draw(c: CanvasItem, feet: Vector2, pose: int, t: float, face_right: bool, scale: float = 2.0) -> void:
	var f := frame_for(pose, t)
	var src := Rect2((f % COLS) * FW, (f / COLS) * FH, FW, FH)
	var w := FW * scale
	var h := FH * scale
	var dst := Rect2(feet.x - w / 2.0, feet.y - h + 2.0 * scale, w, h)
	c.draw_circle(feet + Vector2(0, -2), 14.0 * scale / 2.0, Color(0, 0, 0, 0.18))      # soft shadow
	if face_right:
		c.draw_set_transform(Vector2(feet.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		c.draw_texture_rect_region(_sheet(), Rect2(-w / 2.0, dst.position.y, w, h), src)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		c.draw_texture_rect_region(_sheet(), dst, src)
