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
	var m = player.motion
	var speed: float = m.travel.length()
	var origin := (size*0.065).round()
	draw_rect(Rect2(origin,Vector2(324,120)),INK)
	draw_rect(Rect2(origin,Vector2(4,120)),MINT)
	label(origin+Vector2(19,24),"FALLING GARDEN    /    05" if player.combat and player.combat.garden else "FOOTWORK    /    04",14,MINT)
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
		if not player.locked and c.selected:
			var at: Vector3 = c.selected.global_position+Vector3.UP*2.22
			if not player.camera.is_position_behind(at):
				draw_arc(player.camera.unproject_position(at),8,0,TAU,20,GOLD,3,true)
	var hint := "Alt + LMB   Form / release     Ctrl + LMB   Pull / shield     Add Alt   Pin     Air + Shift + LMB   Dart"
	if c and c.garden:
		var garden = c.garden
		var w = garden.wind
		var box := Vector2(size.x-origin.x-270,origin.y)
		draw_rect(Rect2(box,Vector2(270,52)),INK)
		draw_rect(Rect2(box,Vector2(4,52)),GOLD)
		label(box+Vector2(18,33),"GOLD   %03d" % garden.gold,18,GOLD)
		label(box+Vector2(160,33),"LIVES   %d" % garden.lives,18,MINT)
		hint = "LMB   Strike     Shift + LMB   Heavy     Alt + LMB   Dig / fire     Ctrl + LMB   Pull / shield     Air + Shift + LMB   Dart"
		if w.mode==w.HELD:
			hint = "LMB   Cut     Hold Shift + Space   Second drive     Hold Space   Glide     Air + Alt + LMB   Throw"
		elif w.mode!=w.LOST:
			hint = "Ctrl + LMB   Recall blade     RMB   Focus     LMB   Strike"
			if not player.camera.is_position_behind(w.position):
				var spot: Vector2 = player.camera.unproject_position(w.position)
				draw_arc(spot,16,0,TAU,32,INK,4,true)
				draw_arc(spot,16,0,TAU,32,MINT,2,true)
		if garden.timer>0:
			draw_rect(Rect2(box+Vector2(0,55),Vector2(270,38)),INK)
			label(box+Vector2(15,80),garden.notice,16,GOLD)
	var bottom := Vector2(origin.x,size.y-origin.y-36)
	draw_rect(Rect2(bottom-Vector2(0,29),Vector2(1030,65)),INK)
	label(bottom+Vector2(14,-7),hint,15,MINT)
	label(bottom+Vector2(14,24),"WASD  Move     RMB  Focus     Alt  Plant     Shift  Intensify     Space  Jump / Kick     Ctrl  Grip     Wheel  Zoom     R  Reset     Esc  Release mouse" if player.active else "Mouse released     /     Click inside the game to resume",15)
