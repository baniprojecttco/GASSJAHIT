extends RefCounted
# Gambar desain baju dari pemesan: bentuk baju + warna + motif.

const SHAPES = {
	"kaos": [[30, 10], [42, 14], [50, 22], [58, 14], [70, 10], [93, 32], [81, 44], [72, 37], [72, 92], [28, 92], [28, 37], [19, 44], [7, 32]],
	"kemeja": [[30, 10], [42, 12], [50, 20], [58, 12], [70, 10], [96, 72], [85, 77], [72, 40], [72, 92], [28, 92], [28, 40], [15, 77], [4, 72]],
	"dress": [[36, 8], [44, 10], [50, 20], [56, 10], [64, 8], [66, 30], [60, 44], [80, 94], [20, 94], [40, 44], [34, 30]],
	"rok": [[30, 14], [70, 14], [84, 90], [16, 90]],
}
const NAMES = {"kaos": "Kaos", "kemeja": "Kemeja", "dress": "Dress", "rok": "Rok"}
const PATTERNS = ["polos", "garis", "kotak", "bunga"]
const COLORS = {
	"Merah Bata": "b4533f", "Biru Navy": "2f4468", "Hijau Sage": "8a9f7d", "Mustard": "d0a03a",
	"Hitam": "26242a", "Putih Gading": "efe6d2", "Pink Dusty": "d49aa0", "Lavender": "a995c4", "Biru Langit": "7fa6cc",
}

static func pattern_texture(col, pattern):
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base = Color(col)
	var dark = base.darkened(0.28)
	var light = base.lightened(0.45)
	img.fill(base)
	match pattern:
		"garis":
			for y in 64:
				if (y / 8) % 2 == 0:
					for x in 64:
						img.set_pixel(x, y, dark)
		"kotak":
			for y in 64:
				for x in 64:
					var a = (x / 8) % 2 == 0
					var b = (y / 8) % 2 == 0
					if a and b:
						img.set_pixel(x, y, dark)
					elif a or b:
						img.set_pixel(x, y, base.darkened(0.12))
		"bunga":
			for c in [Vector2(16, 16), Vector2(48, 48), Vector2(48, 16), Vector2(16, 48)]:
				for y in range(-7, 8):
					for x in range(-7, 8):
						var d = Vector2(x, y).length()
						if d <= 3.0:
							img.set_pixel(int(c.x) + x, int(c.y) + y, Color("e8c34a"))
						elif d <= 7.0 and absf(Vector2(x, y).angle_to(Vector2.RIGHT) * 2.5 - round(Vector2(x, y).angle_to(Vector2.RIGHT) * 2.5)) < 0.32:
							img.set_pixel(int(c.x) + x, int(c.y) + y, light)
	return ImageTexture.create_from_image(img)

# Membuat Control berukuran sz x sz yang menggambar baju.
static func make(garment, col, pattern, sz = 150):
	var root = Control.new()
	root.custom_minimum_size = Vector2(sz, sz)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k = sz / 100.0
	var pts = PackedVector2Array()
	for p in SHAPES.get(garment, SHAPES.kaos):
		pts.append(Vector2(p[0], p[1]) * k)
	var shadow = Polygon2D.new()
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.25)
	shadow.position = Vector2(2, 3)
	root.add_child(shadow)
	var poly = Polygon2D.new()
	poly.polygon = pts
	poly.texture = pattern_texture(col, pattern)
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poly.uv = pts
	root.add_child(poly)
	var line = Line2D.new()
	line.points = pts
	line.closed = true
	line.width = 1.6
	line.default_color = Color(0, 0, 0, 0.45)
	root.add_child(line)
	var base = Color(col)
	match garment:
		"kaos", "dress":
			var neck = Polygon2D.new()
			neck.polygon = PackedVector2Array([Vector2(42, 12) * k, Vector2(50, 26) * k, Vector2(58, 12) * k])
			neck.color = Color("efe6d2")
			root.add_child(neck)
		"kemeja":
			var neck2 = Polygon2D.new()
			neck2.polygon = PackedVector2Array([Vector2(42, 11) * k, Vector2(50, 26) * k, Vector2(58, 11) * k])
			neck2.color = Color("efe6d2")
			root.add_child(neck2)
			for i in 6:
				var b = Polygon2D.new()
				var c = Vector2(50, 32 + i * 10) * k
				var arr = PackedVector2Array()
				for a in 10:
					arr.append(c + Vector2(cos(a / 10.0 * TAU), sin(a / 10.0 * TAU)) * 1.8 * k)
				b.polygon = arr
				b.color = Color("f4f0e4")
				root.add_child(b)
		"rok":
			var band = Polygon2D.new()
			band.polygon = PackedVector2Array([Vector2(30, 14) * k, Vector2(70, 14) * k, Vector2(70.8, 22) * k, Vector2(29.2, 22) * k])
			band.color = base.darkened(0.35)
			root.add_child(band)
	return root
