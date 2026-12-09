extends Node
var fails := 0
func check(ok: bool, name: String):
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: fails += 1
func walk(p, to: Vector3):
	for i in 360:
		var d: Vector3 = to - p.position
		d.y = 0
		if d.length() < 0.15: break
		p.auto_dir = d.normalized()
		await get_tree().physics_frame
	p.auto_dir = Vector3.ZERO
func aim(p, at: Vector3):
	p.rotation.y = 0
	p.cam.look_at(at)
	await get_tree().physics_frame
func _ready():
	var m = load("res://scenes/Main.tscn").instantiate()
	add_child(m)
	m.new_game()
	check(m.veil.color.a == 1.0 and m.player == null and not m.intro_ready, "新遊戲先進入全黑過場")
	await get_tree().create_timer(4.6).timeout
	check(m.intro_ready, "Click to Continue 出現後可點擊")
	m.enter_game()
	var p = m.player
	var route := [Vector3(0,0,0.2), Vector3(-0.72,0,-1.2), Vector3(-0.72,0,-5.4), Vector3(-0.72,0,-6.4), Vector3(0.72,0,-6.4), Vector3(0.72,0,-5.5), Vector3(0.72,0,-1.8), Vector3(0.72,0,-0.9), Vector3(2.0,0,-1.0), Vector3(2.35,0,-2.0), Vector3(2.35,0,-6.9), Vector3(1.5,0,-7.0), Vector3(0.5,0,-7.0), Vector3(0.5,0,-8.0), Vector3(0.5,0,-9.5), Vector3(1.3,0,-10.5)]
	for w in route:
		await walk(p, w)
		print("  路徑 ", w, " -> ", p.position, " 樓層 ", m.cur_floor())
	check(Game.done("reach3f") and m.cur_floor() == 3, "從大門走到 3F 並完成目標")
	m.use("block_up")
	check(m.sub.text in m.UPMSG, "往 4F 被擋並顯示提示")
	m.use("block_b1")
	check(m.sub.text in m.DOWNMSG, "往 B1 被擋並顯示提示")
	check(abs(p.position.y - 5.6) < 0.15 and p.position.x > 1.0, "走到三樓走廊 " + str(p.position))
	await aim(p, Vector3(2, 6.8, -10.5))
	check(p.target() != null and p.target().id == "door301", "準星命中房門")
	p.target().interact()
	await get_tree().create_timer(1.0).timeout
	await walk(p, Vector3(3.2,0,-10.5))
	check(p.position.x > 3.0, "穿過房門")
	for pair in [["switch", Vector3(2.11,6.9,-9.75)], ["lease", Vector3(4.7,6.43,-12.75)]]:
		if pair[0] == "lease": await walk(p, Vector3(5.4,0,-11.8))
		await aim(p, pair[1])
		var t = p.target()
		check(t != null and t.id == pair[0], "互動 " + pair[0])
		if t: t.interact()
		m.close()
	await walk(p, Vector3(5.5,0,-11))
	for pair in [["table", Vector3(4.1,6.41,-12.9)], ["wardrobe", Vector3(6.8,6.8,-12.9)], ["curtain", Vector3(7.9,7,-11)]]:
		await aim(p, pair[1])
		await m.photo()
		check(Game.done("shot_" + pair[0]), "拍照 " + pair[0])
	m.notebook()
	m.close()
	check(m.ready_to_sleep(), "教學目標完成")
	m.inspect_lease()
	for i in 3: await get_tree().process_frame
	var I = m.insp
	check(not m.try_hotspot(I.cam.unproject_position(I.hot.global_position)), "正面看不到背面線索")
	I.obj.rotation.y = PI
	check(m.try_hotspot(I.cam.unproject_position(I.hot.global_position)) and "O00" in Game.data.evidence_ids, "旋轉後找到背面線索")
	m.close()
	m.notebook()
	m.turn(1)
	check(m.spread == 1 and m.in_book, "筆記翻頁")
	m.turn(9)
	check(m.spread == 3 and m.page_sections(4)[0][1].contains("目前位置") and m.page_sections(3)[0][1].count("???") == 4, "翻到最後頁、人物只顯示 ???")
	var im := Image.create(64, 36, false, Image.FORMAT_RGB8)
	im.save_png("user://photo_table.png")
	m.notebook()
	m.turn(2)
	m.zoom_photo(ImageTexture.create_from_image(im), Rect2(100, 100, 380, 214))
	check(m.zoom != null and is_instance_valid(m.zoom), "照片放大開始")
	await get_tree().create_timer(0.5).timeout
	var pr: Rect2 = Rect2(m.zpic.position, m.zpic.size)
	check(pr.get_center().distance_to(m.hud.size / 2) < 2 and pr.size.x > 380, "放大後置中 " + str(pr))
	check(m.zoom.get_meta("xb").visible, "X 按鈕出現")
	m.close_zoom()
	await get_tree().create_timer(0.5).timeout
	check(m.zoom == null, "縮小後關閉")
	m.close()
	Game.reset()
	check(Game.load_game() and "E00" in Game.data.evidence_ids, "存讀檔")
	await walk(p, Vector3(6.4,0,-10))
	await aim(p, Vector3(6.9,6.0,-8.8))
	check(p.target() != null and p.target().id == "bed", "命中床")
	await m.sleep()
	check(Game.data.chapter == 1, "序章結束")
	print("失敗數 ", fails)
	get_tree().quit(fails)
