extends Control

var player
const WHITE := Color("f2f6ee")
const GOLD := Color("ffc66c")
const MINT := Color("65e4d1")
const INK := Color("142937ee")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt: float) -> void:
	queue_redraw()

func label(at: Vector2, message: String, px: int, color: Color = WHITE) -> void:
	draw_string(ThemeDB.fallback_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	if not player:
		return
	if not debug and player.combat and player.combat.garden:
		play_view(player.combat)
		return
	var m = player.motion
	var speed: float = m.travel.length()
	var origin := (size*0.065).round()
	draw_rect(Rect2(origin,Vector2(324,120)),INK)
	draw_rect(Rect2(origin,Vector2(4,120)),MINT)
	label(origin+Vector2(19,24),"FALLING GARDEN    /    07" if player.combat and player.combat.garden else "FOOTWORK    /    04",14,MINT)
	label(origin+Vector2(18,57),m.flight_name if player.airborne else m.NAMES[m.mode],26)
	label(origin+Vector2(203,55),"%4.1f m/s" % speed,19,GOLD)
	for i in 3:
		var corner := origin+Vector2(19+72*i,72)
		var on: bool = (m.mode & (1<<i)) != 0
		draw_rect(Rect2(corner,Vector2(64,24)),MINT if on else Color("354c5c"))
		label(corner+Vector2(10,17),["ALT","RMB","SHIFT"][i],14,INK if on else WHITE)
	label(origin+Vector2(242,89),"GRIP" if player.traversal.hanging else "WALL" if player.traversal.available else "AIR" if player.airborne else ("LOW" if player.crouching else "LAND" if player.landing>0 else "FLOOR"),13,GOLD)
	draw_rect(Rect2(origin+Vector2(19,106),Vector2(285,5)),Color("415764"))
	draw_rect(Rect2(origin+Vector2(19,106),Vector2(285*speed/m.CHARGE_MAX,5)),GOLD)
	var center := size/2
	if player.locked:
		var point: Vector2 = player.camera.unproject_position(player.focus_point)
		var diamond := PackedVector2Array()
		for i in 5:
			diamond.append(point+Vector2.UP.rotated(i*PI/2)*12)
		draw_polyline(diamond,INK,5,true)
		draw_polyline(diamond,Color("a1acb6") if player.obstructed else GOLD,2.5,true)
		if player.obstructed:
			draw_line(point-Vector2(11,-11),point+Vector2(11,-11),WHITE,2,true)
	else:
		draw_circle(center,5,INK)
		draw_circle(center,3,WHITE)
	var c = player.combat
	if c:
		var status: String = c.LABELS[c.state]
		if c.dash_time>0:
			status = "Dart"
		if c.hand:
			status += "   %d%%" % roundi(c.hand.mass*100)
		draw_rect(Rect2(origin+Vector2(0,124),Vector2(324,38)),INK)
		label(origin+Vector2(18,149),status,17,GOLD)
		label(origin+Vector2(220,149),"T  Test hit",14,MINT)
		if not player.locked and c.selected and not c.garden:
			var at: Vector3 = c.selected.global_position+Vector3.UP*2.22
			if not player.camera.is_position_behind(at):
				draw_arc(player.camera.unproject_position(at),8,0,TAU,20,GOLD,3,true)
	var hint := "Alt + LMB   Form / release     Ctrl + LMB   Pull / shield     Add Alt   Pin     Air + Shift + LMB   Dart"
	if c and c.garden:
		var garden = c.garden
		var w = garden.wind
		var gob = garden.gob
		var coral := Color("ff7965")
		if garden.hurt_time>0:
			draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.13,0.07,garden.hurt_time*0.42))
		draw_rect(Rect2(origin+Vector2(0,166),Vector2(324,41)),INK)
		label(origin+Vector2(18,192),"HP",15,WHITE)
		for i in 3:
			draw_rect(Rect2(origin+Vector2(54+39*i,180),Vector2(35,12)),MINT if garden.hp>i else Color("425764"))
		label(origin+Vector2(197,192),"G   Respawn foe",14,GOLD)
		var head: Vector3 = gob.position+Vector3.UP*1.99
		if gob.hp>0 and not player.camera.is_position_behind(head):
			var bar: Vector2 = player.camera.unproject_position(head).round()-Vector2(52,15)
			if c.selected==gob:
				draw_circle(bar+Vector2(52,-7),4,GOLD)
			draw_rect(Rect2(bar,Vector2(104,36)),INK)
			label(bar+Vector2(8,15),gob.state.to_upper(),12,GOLD if gob.state in ["Lunge","Thrust","Throw"] else WHITE)
			for i in 3:
				draw_rect(Rect2(bar+Vector2(8+i*30,20),Vector2(28,7)),coral if gob.hp>i else Color("425764"))
			draw_rect(Rect2(bar+Vector2(8,30),Vector2(88*gob.tilt,3)),GOLD)
		var box := Vector2(size.x-origin.x-270,origin.y)
		draw_rect(Rect2(box,Vector2(270,52)),INK)
		draw_rect(Rect2(box,Vector2(4,52)),GOLD)
		label(box+Vector2(18,33),"GOLD   %03d" % garden.gold,18,GOLD)
		label(box+Vector2(160,33),"LIVES   %d" % garden.lives,18,MINT)
		hint = "LMB   Strike     Shift + LMB   Heavy     Alt + LMB   Dig / fire     Ctrl + LMB   Pull / shield     Air + Shift + LMB   Dart"
		if w.mode==w.HELD:
			hint = "LMB   Cut     Hold Shift + Space   Second drive     Hold Space   Glide     Air + Alt + LMB   Throw"
		elif w.mode not in [w.LOST,w.STOLEN]:
			hint = "Ctrl + LMB   Recall blade     RMB   Focus     LMB   Strike"
			if not player.camera.is_position_behind(w.position):
				var spot: Vector2 = player.camera.unproject_position(w.position)
				draw_arc(spot,16,0,TAU,32,INK,4,true)
				draw_arc(spot,16,0,TAU,32,MINT,2,true)
		if gob.spear.mode in [gob.spear.CAPTURED,gob.spear.RECALL]:
			hint = "Spear caught     RMB   Aim     Release LMB   Throw     Shift   Intensify"
		if garden.timer>0:
			draw_rect(Rect2(box+Vector2(0,55),Vector2(270,38)),INK)
			label(box+Vector2(15,80),garden.notice,16,GOLD)
	var bottom := Vector2(origin.x,size.y-origin.y-36)
	draw_rect(Rect2(bottom-Vector2(0,29),Vector2(1030,65)),INK)
	label(bottom+Vector2(14,-7),hint,15,MINT)
	label(bottom+Vector2(14,24),"WASD  Move     RMB  Focus     Alt  Plant     Shift  Intensify     Space  Jump / Kick     Ctrl  Grip     Wheel  Zoom     R  Reset     Esc  Release mouse" if player.active else "Mouse released     /     Click inside the game to resume",15)

var debug := false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3:
		debug = not debug

func gem(pos: Vector2, r: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*r,pos+Vector2.RIGHT*r,pos+Vector2.DOWN*r,pos+Vector2.LEFT*r]),tint)

func ribbon(pos: Vector2, w: float, h: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(w-h*.5,0),pos+Vector2(w,h*.5),pos+Vector2(w-h*.5,h),pos+Vector2(0,h)]),tint)

func message(at: Vector2, s: String) -> void:
	var width := ThemeDB.fallback_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var corner := at-Vector2(width*.5,0)
	ribbon(corner-Vector2(16,24),width+38,34,INK)
	label(corner,s,17,WHITE)

func play_view(c) -> void:
	var world = c.garden
	var w = world.wind
	var g = world.gob
	var anchor := (size*.066).round()+Vector2(24,21)
	if world.hurt_time>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.16,.08,world.hurt_time*.45))
	ribbon(anchor-Vector2(0,15),214,27,GOLD)
	ribbon(anchor-Vector2(-1,13),210,23,INK)
	for i in 3:
		ribbon(anchor+Vector2(21+i*60,-9),60,15,MINT if world.hp>i else Color("455164"))
		if world.hp>i:
			ribbon(anchor+Vector2(21+i*60,-9),55,4,Color("c4ffe3"))
		gem(anchor+Vector2(38+i*21,23),9,INK)
		gem(anchor+Vector2(38+i*21,23),6,GOLD if i<world.lives else Color("4f5c65"))
	gem(anchor,33,GOLD)
	gem(anchor,30,INK)
	# A broken ring echoes the gates on the horizon.
	draw_arc(anchor,16,-.58,PI+.58,32,MINT,3,true)
	gem(anchor+Vector2.UP*5,11,WHITE)
	gem(anchor+Vector2.UP*5,6,INK)
	gem(anchor+Vector2.DOWN*10,4,GOLD)
	var coin := Vector2(size.x-anchor.x-78,anchor.y)
	ribbon(coin,103,32,INK)
	gem(coin+Vector2.DOWN*16,17,INK)
	gem(coin+Vector2.DOWN*16,12,GOLD)
	gem(coin+Vector2.DOWN*16,6,Color("b57530"))
	label(coin+Vector2(22,23),"%03d"%world.gold,19,GOLD)
	var air: bool = player.airborne or w.mode==w.HELD
	var rock: bool = c.state in [c.FORM,c.GATHER,c.PIN,c.PULL,c.GUARD]
	var base := Vector2(anchor.x,size.y-anchor.y)
	for i in 2:
		var spot := base+Vector2(i*54,0)
		gem(spot,28,(MINT if air else GOLD) if i==int(air) or rock and i==0 else INK)
		gem(spot,25,INK)
		if i==0:
			for j in 3:
				gem(spot+Vector2((j-1)*7,5 if j!=1 else -4),7,GOLD if rock or not player.airborne else Color("81909a"))
		else:
			for j in 2:
				draw_arc(spot+Vector2(4-j*7,j*7-4),6,-PI*.59,PI*.56,16,MINT if air else WHITE,2,true)
				draw_line(spot+Vector2(-11,j*7+2),spot+Vector2(4-j*7,j*7+2),MINT if air else WHITE,2,true)
	if c.state!=c.READY or w.mode==w.HELD:
		ribbon(base+Vector2(86,-16),145,32,INK)
		label(base+Vector2(96,6),c.LABELS[c.state] if c.state!=c.READY else "Wind Sword",16,WHITE)
	var center := size*.5
	var point: Vector2 = player.camera.unproject_position(player.focus_point) if player.locked else center
	draw_circle(point,4,INK)
	draw_circle(point,2,WHITE)
	if player.locked:
		for i in 4:
			var dir := Vector2.UP.rotated(i*PI/2)
			draw_line(point+dir*8,point+dir*15,INK,5,true)
			draw_line(point+dir*8,point+dir*15,GOLD if not player.obstructed else WHITE,2,true)
		if player.obstructed:
			draw_line(point-Vector2(9,-9),point+Vector2(9,-9),WHITE,2,true)
	if c.hand:
		draw_arc(point,21,-PI/2,1.5*PI,48,INK,5,true)
		draw_arc(point,21,-PI/2,-PI/2+TAU*c.hand.mass,48,GOLD if c.hand.mass>=.75 else MINT,3,true)
		gem(point-Vector2(21,0),3,WHITE)
	var head: Vector3 = g.position+Vector3.UP*1.75
	if g.hp>0 and player.camera.is_position_in_frustum(head):
		var at: Vector2 = player.camera.unproject_position(head)
		ribbon(at-Vector2(34,4),70,10,INK)
		for i in g.hp:
			ribbon(at+Vector2(i*21-31,-2),21,6,Color("ff7457"))
		if g.tilt>0:
			draw_line(at+Vector2(-31,7),at+Vector2(-31+62*g.tilt,7),GOLD,3)
		if g.state in ["Lunge","Thrust","Throw"]:
			gem(at-Vector2(0,19),14,INK)
			label(at+Vector2(-3,-13),"!",17,GOLD)
		elif c.selected==g:
			gem(at-Vector2(0,12),5,GOLD)
	if w.mode not in [w.HELD,w.LOST,w.STOLEN] and not player.camera.is_position_behind(w.position):
		var spot: Vector2 = player.camera.unproject_position(w.position)
		for i in 2:
			draw_arc(spot,19,i*PI+.35,i*PI+2.79,20,INK,4,true)
			draw_arc(spot,19,i*PI+.35,i*PI+2.79,20,MINT,2,true)
	if not player.active:
		message(Vector2(center.x,size.y-anchor.y),"Click to resume")
	elif world.timer>0:
		message(Vector2(center.x,size.y*.19),world.notice)
	elif g.spear.mode==g.spear.CAPTURED:
		message(Vector2(center.x,size.y-anchor.y),"Release LMB to throw")
