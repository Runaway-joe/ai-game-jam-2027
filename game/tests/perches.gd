extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var failures := 0
	var level = load("res://garden.tscn").instantiate()
	root.add_child(level)
	var g=level.gob
	var p=level.combat.p
	for i in 8:
		await physics_frame
	for v in [Vector3(-10,3,-6),Vector3(10,4,3),Vector3(7,5,-10),Vector3(1,2.45,-6)]:
		g.respawn()
		p.position=v+Vector3.UP*.02
		g.position=v.slide(Vector3.UP)+Vector3(0,.05,2.3)
		g.alert=true
		for i in 300:
			await physics_frame
			if g.spear.mode==g.spear.INBOUND:
				print(v," launched ",i," from ",g.position)
				break
			if i==299:
				failures += 1
				print("miss ",v," ",g.position,g.state,g.inaccessible)
	print("4 perch checks, ",failures," failures")
	quit(int(failures>0))
