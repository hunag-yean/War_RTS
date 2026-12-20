extends RefCounted
const Ink=preload("res://battle_ink.gd")
## Combat cues use fractional simulation time, including paused and double speed.
static func action(v,p,foot:Vector2):
	var t:float=v.g.tick+v.elapsed/v.Sim.STEP
	var role:int=p.variant
	var dir:=Vector2(p.facing).normalized()
	var side:=dir.orthogonal()
	var hand:=foot-Vector2(0,36)+dir*12.
	var age:float=t-p.last_strike
	var shield:float=p.flash-t
	var s=v.surface
	if shield>0 and role in [0,2,3]:
		s.draw_arc(hand,19,dir.angle()-.92,dir.angle()+.92,12,Color(1,.89,.54,shield),4,true)
		for k in 4:
			var ray:=dir.rotated(k*.64-.96)
			s.draw_line(hand+ray*21,hand+ray*(22+8*shield),Color(1,1,.85,shield),2,true)
	if age<0 or p.prev!=p.at and age>2.: return
	var prep:=clampf(1.-(p.wait-t)/1.6,0.,1.) if p.wait>t and p.target and age>2. else 0.
	if age>2. and not prep: return
	var f:=clampf(age*.5,0.,1.)
	var fade:=1.-smoothstep(.32,1.,f)
	var gleam:=Color(1,.92,.7,fade)
	match role:
		1,8:
			var tip:=hand+dir*12.
			var back:=hand-dir*(3.+prep*17.)
			for signum in [-1,1]:
				s.draw_line(tip+side*14.*signum,back,Color(1,.89,.7,.72),1.15,true)
			if prep: s.draw_line(back,tip+dir*6.,Color("ffe4ab"),2,true)
		2:
			var tip:=hand+dir*(16.+26.*sin(PI*f)-12.*prep)
			s.draw_line(tip-dir*38.,tip,Color("41220e"),4,true)
			s.draw_line(tip-dir*38.,tip,Color("bc8c58"),2,true)
			s.draw_colored_polygon([tip+dir*10.,tip+side*3.,tip-side*3.],Color("dfeefa"))
		4:
			if prep:
				s.draw_line(hand,hand-dir*23.*prep-Vector2(0,20),Color("9a683a"),4,true)
			else:
				var key:=[role,f]
				if not v.weapon_shapes.has(key):
					var smoke:=Ink.new()
					for k in 6: smoke.disc(Vector2((k-2.5)*8.,0),4+f*7,Color(.84,.69,.43,.34*fade))
					v.weapon_shapes[key]=smoke
				v.weapon_shapes[key].draw(s,foot-dir*f*22.-Vector2(0,8*f),side.angle())
		5,6:
			var hue:=Color("7fffd5") if role==5 else (Color("ff8959") if p.red else Color("92c3ff"))
			var center:=hand-Vector2(0,17)
			var key:=[hue,f,prep]
			if not v.weapon_shapes.has(key):
				var spell:=Ink.new()
				for i in 3:
					var point:=Vector2.from_angle(t*3+i*TAU/3)*(7+f*12.-prep*12.)
					spell.disc(point,2.4,Color(hue,maxf(prep,fade)))
				spell.arc(Vector2.ONE*(6+f*14.),18,Color(hue,.86*maxf(fade,prep)),1.8)
				v.weapon_shapes[key]=spell
			v.weapon_shapes[key].draw(s,center)
		_:
			var a:=dir.angle()-.98+f*1.98
			if prep: return
			var length:=32. if role==3 else 23.
			var key:=[length,fade]
			if not v.weapon_shapes.has(key):
				var slash:=Ink.new()
				for j in 5:
					slash.arc(Vector2.ONE*(length-j*1.4),9,Color(gleam,fade*(.8-j*.15)),1.6,-.68,.89)
				v.weapon_shapes[key]=slash
			v.weapon_shapes[key].draw(s,hand,a)
