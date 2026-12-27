extends Node
# Cek HP: kontrol yang melebihi lebar layar HP.
func _ready():
	Engine.set_meta("skip_intro", true)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.3).timeout
	Game.new_game("Normal", "Rani", true)
	main.close()
	Game.s.level = 5
	Game.s.money = 40000000
	Game.s.day = 30
	Extra.on_day_start()
	for i in 4:
		Game.spawn_customer()
	Game.spawn_dm()
	Game.spawn_dm()
	Extra.take_loan(1)
	Extra.branch_buy()
	Extra.intern_start("Kasir")
	var bad = 0
	for app in ["home", "pesan", "dompet", "misi", "kontak", "kalender", "prestasi", "peringkat", "bank", "grosir", "cabang", "foto"]:
		main.phone_app = app
		main.open(main.show_phone)
		await get_tree().create_timer(0.25).timeout
		await get_tree().process_frame
		var lim = Rect2(464, 52, 352, 616)
		var n = _walk(main.body, lim, app)
		bad += n
		print("%s: %d melebihi" % [app, n])
	print("TOTAL melebihi: %d" % bad)
	get_tree().quit()

func _walk(n, lim, app):
	var c = 0
	if n is Control and n.is_visible_in_tree():
		var r = n.get_global_rect()
		if r.size.x > 4 and lim.size.x > 0 and (r.end.x > lim.end.x + 1.5 or r.position.x < lim.position.x - 1.5):
			if not (n is ScrollBar) and n != n.owner:
				if lim.has_point(r.get_center()) or true:
					var p = n
					var skip = false
					while p != null:
						if p == main_modal_guard:
							break
						p = p.get_parent()
					print("   [%s] %s %s %s" % [app, n.get_class(), str(n.get("text")) if "text" in n else "", r])
					c += 1
	for ch in n.get_children():
		c += _walk(ch, lim, app)
	return c

var main_modal_guard = null
