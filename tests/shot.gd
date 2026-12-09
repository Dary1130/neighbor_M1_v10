extends Node
func _ready():
	var m = load("res://scenes/Main.tscn").instantiate()
	add_child(m)
	m.menu()
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/menu.png")
	m.new_game()
	await get_tree().create_timer(4.6).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/intro.png")
	m.enter_game()
	var w = m.world
	for v in [[Vector3(0,0.05,7.6),0,0.25,"lobby"],[Vector3(0,0.05,0.0),0,0.0,"stairs"],[Vector3(-0.72,5.65,-0.8),0.0,0.15,"corr"]]:
		m.player.position = v[0]; m.player.rotation.y = v[1]; m.player.cam.rotation.x = v[2]
		m.hud.visible = false
		for i in 8: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % v[3])
	m.hud.visible = true
	Game.mark("door"); Game.mark("lease"); Game.add_evidence("E00")
	m.notebook()
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/b1.png")
	m.turn(1)
	m.zoom_photo(ImageTexture.create_from_image(Image.create(64,36,false,Image.FORMAT_RGB8)))
	m.zoom.queue_free()
	m.zoom = null
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/b2.png")
	m.inspect_lease()
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/i1.png")
	m.insp.obj.rotation = Vector3(0.3, PI - 0.4, 0)
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/i2.png")
	get_tree().quit()
