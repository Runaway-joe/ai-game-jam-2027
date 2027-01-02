extends SceneTree
var failures := 0
var checks := 0
func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",title)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var level = load("res://garden.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for i in 4:
		await physics_frame
	var p = level.get_node("Player")
	var w = level.wind
	var c = level.combat
	var soil = level.soil
	var dt := 1.0/60
	check(not p.airborne and c.targets.size()==1,"spawn")
	c.command(0,true,true,false,false)
	c.command(0,false,false,false,false)
	var cell = soil.cells[Vector2i(0,6)]
	check(is_equal_approx(cell.mesh.size.y,4.64),"jab depth")
	check(is_equal_approx(cell.get_child(0).get_child(0).shape.size.y,4.64),"matching collider")
	soil.draw_mass(Vector3(-8,0,9),1,true)
	check(soil.cells[Vector2i(-7,9)].mesh.size.y<5 and soil.cells[Vector2i(-8,9)].mesh.size.y>4.64,"broad cut")
	for i in 16:
		soil.draw_mass(Vector3(0,cell.position.y*2+5,6),0.12,true)
	check(not cell.visible and soil.draw_mass(Vector3(0,-5,6),0.12,true)==0,"exhaustion")
	c.embed(Vector3(11,2,11),Vector3.UP,0.72)
	c.source_soil = false
	c.source_step = c.steps[0]
	check(is_equal_approx(c.mass_at_source(0.12,true),0.12),"mine ledge")
	check(is_equal_approx(c.mass_at_source(1,true),0.6) and c.steps.is_empty(),"ledge depletion")
	p.position = Vector3(-2,1,-2)
	for i in 4:
		await physics_frame
	check(level.gold==100,"gold once")
	p.position = Vector3(1,2.45,-6)
	for i in 4:
		await physics_frame
	check(w.mode==w.ESCAPING,"sword chest")
	p.position = Vector3(-7,0,4)
	var boosts := 0
	for i in 950:
		var vy: float = w.speed.y
		w._physics_process(dt)
		if vy<0 and w.speed.y>0:
			boosts += 1
		if w.mode==w.LOST:
			break
	check(boosts>=3 and w.mode==w.LOST,"repeated bounce then loss")
	level.die()
	check(level.gold==100 and not cell.visible and level.lives==2 and level.lids[1].rotation.x==0,"death persistence")
	p.position = Vector3(-7,0,4)
	w.spawn(p.position+Vector3(0,2,-5))
	c.command(dt,true,false,true,false)
	check(w.mode==w.RETURNING and c.hand==null,"priority")
	for i in 22:
		w._physics_process(dt)
	c.finish()
	check(w.mode==w.HELD,"recalled")
	p.airborne = true
	p.motion.boosted = true
	p.velocity.y = -0.1
	w.flight(dt,true,true)
	check(w.drive>0 and p.velocity.y>9,"drive")
	p.velocity.y = -3
	w.flight(0.5,true,true)
	check(w.glide and p.velocity.y > -2,"glide")
	w.flight(dt,false,false)
	p.traversal.push_off(p,Vector3.RIGHT,{"axes":Vector2.ZERO,"yaw":0,"shift":true})
	check(not w.used,"wall kick recharges drive")
	p.velocity.y = -0.1
	w.flight(dt,true,false)
	check(w.glide and not w.used,"early Shift release")
	w.flight(dt,false,false)
	check(not w.glide,"release")
	c.previous = false
	p.position = Vector3(1,0.1,4)
	c.aim_point = Vector3(1,1,-5)
	c.command(dt,true,true,false,false)
	check(w.mode==w.THROWN,"air throw")
	for i in 25:
		w._physics_process(dt)
	check(c.targets[0].hp==1 and w.mode==w.STUCK,"pierce and embed")
	w.recall()
	for i in 35:
		w._physics_process(dt)
	check(w.mode==w.HELD,"recover embedded")
	c.finish()
	c.hand = c.new_stone(c.chest()+c.chest().direction_to(c.aim_point)*1.25,1)
	c.hand.form_shield()
	c.state = c.GUARD
	c.test_shot()
	for i in 32:
		c.tick_shots(dt)
	check(w.mode==w.HELD and c.hand.mass<1,"shield protects blade")
	c.finish()
	c.test_shot()
	for i in 32:
		c.tick_shots(dt)
	check(w.mode==w.ESCAPING and level.hp==2,"unblocked hit drops sword and costs HP")
	p.airborne = false
	c.previous = false
	c.command(dt,true,false,false,true)
	check(w.lunge().length()>5,"heavy step")
	level.die()
	check(level.lives==1,"last life")
	level.die()
	for i in 5:
		await process_frame
	check(current_scene!=null and current_scene.lives==3 and current_scene.gold==0 and current_scene.soil.cells[Vector2i(0,6)].visible,"full reset")
	var fresh = current_scene
	var new_player = fresh.get_node("Player")
	new_player.position = Vector3(20,-11,4)
	for i in 3:
		await physics_frame
	check(fresh.lives==2 and new_player.position.y>-1,"fall and respawn")
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	new_player._unhandled_input(key)
	for i in 5:
		await process_frame
	check(current_scene.lives==3,"manual restart")
	var combat = current_scene.combat
	combat.aim_point = Vector3(0,0,3)
	for i in 60:
		combat.command(dt,true,false,true,false)
	check(combat.state==combat.PULL and current_scene.soil.cells[Vector2i(0,3)].mesh.size.y<5,"remote soil")
	print(checks," garden checks, ",failures," failures")
	quit(failures)
