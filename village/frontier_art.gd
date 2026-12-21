extends RefCounted
## Both atlases contain three trades, five states. Bounds include a transparent gutter.
const SHEETS=[preload("res://art/blue304.png"),preload("res://art/clan304.png")]
const TRADES=[1,2,4]
const SPECIAL=[1,2,3,4,5,6,7,8,9,10,15]
const CUTS=[
	[
	[Rect2(26,141,284,154),Rect2(340,29,292,265),Rect2(654,14,307,280),Rect2(978,18,306,275),Rect2(1297,101,302,192)],
	[Rect2(58,487,226,140),Rect2(375,357,229,269),Rect2(713,309,191,316),Rect2(1020,309,216,316),Rect2(1319,481,258,146)],
	[Rect2(16,738,305,194),Rect2(339,645,300,287),Rect2(658,639,303,293),Rect2(980,641,301,291),Rect2(1297,741,302,191)]
	],[
	[Rect2(18,130,306,171),Rect2(333,26,306,276),Rect2(646,7,323,294),Rect2(973,6,320,295),Rect2(1294,109,316,192)],
	[Rect2(49,455,234,174),Rect2(373,350,236,279),Rect2(687,301,236,328),Rect2(1012,305,237,324),Rect2(1320,463,273,166)],
	[Rect2(10,745,317,198),Rect2(327,655,316,288),Rect2(645,648,321,299),Rect2(970,652,321,295),Rect2(1291,731,321,216)]
	]
]
static func stage(progress:float,hp:float) -> int:
	if progress<.3: return 0
	if progress<.71: return 1
	if progress<1.: return 2
	return 3 if hp<.62 else 2

static func fit(row:int,state:int,clan:bool,box:Rect2,src:Rect2) -> Rect2:
	var width:=box.size.x
	if row==1: width*=.74 if state==4 else (.68 if clan else .60)
	var h:=minf(width*src.size.y/src.size.x,box.size.y*(1.08 if row==1 else 1.))
	return Rect2(box.get_center().x-width*.5,box.end.y-h,width,h)

static func site(v,trade:int,clan:bool,state:int,box:Rect2,tint:Color,working:=false):
	var row:=TRADES.find(trade)
	if row<0:
		if trade in SPECIAL: preload("res://craft.gd").site(v,trade,clan,state,box,tint,working)
		return
	var src:Rect2=CUTS[int(clan)][row][state]
	var r:=fit(row,state,clan,box,src)
	var width:=r.size.x
	var at:=Vector2(r.get_center().x,r.end.y)
	v.surface.draw_texture_rect_region(SHEETS[int(clan)],r,src,tint)
	if not v.enhanced or v.atlas: return
	var t:float=v.g.tick*v.Sim.STEP+v.elapsed
	if working:
		for i in 5:
			var a:=fposmod(t*1.3+.21*i,1.)
			var mote:=at+Vector2((i-2)*width*.17+sin(3*a+i)*4,-8-a*22)
			v.surface.draw_circle(mote,2+6*a,Color(.92,.73,.46,(1.-a)*.32))
	elif state==2 and row==0:
		var pit:=r.position+r.size*Vector2(.65 if not clan else .60,.68 if not clan else .62)
		for i in 4:
			var a:=fposmod(t*1.8+.23*i,1.)
			v.surface.draw_circle(pit,3.+5.*a,Color(1.,.58,.12,.13*(1.-a)))
			v.surface.draw_circle(pit+Vector2(5*sin(6*a+i),-a*16),1.15,Color(1.,.9,.4,1.-a))
	elif state==2 and row==1:
		var lamp:=r.position+r.size*Vector2(.48,.38 if clan else .37)
		v.surface.draw_circle(lamp,6.5+sin(t*6),Color(1,.67,.22,.14))
	elif state==4:
		for i in 8:
			var a:=fposmod(t*.97+.13*i,1.)
			var coal:=at+Vector2((i-4)*10+4*sin(4*a+i),-10-29*a)
			v.surface.draw_circle(coal,1.8-a,Color(1.,.57,.15,(1.-a)*.92*tint.a))

# Reserve a short lane above each visible head, after all portraits have been drawn.
# Auxiliary markers are drawn only on actual casts, arrow releases and sword strokes.
# Keep the flames inside the broken roof. Each tongue bends and rises at its own pace.
static func scorch(v,box:Rect2,trade:int,clan:bool,critical:bool):
	if v.atlas: return
	var tick:float=v.g.tick+v.elapsed/v.Sim.STEP
	var anchors:=[Vector2(.62,.4),Vector2(.43,.62),Vector2(.73,.68)]
	if trade==2: anchors=[Vector2(.53,.28),Vector2(.45,.45),Vector2(.57,.64)]
	elif trade==4: anchors=[Vector2(.47,.4),Vector2(.73,.69),Vector2(.51,.67)]
	if clan and trade==1: anchors[0].x=.36
	var canvas=v.surface
	for n in (3 if critical else 2):
		var origin:Vector2=box.position+box.size*anchors[n]
		var time:float=tick*.79+n*4.9+box.position.x
		var scale:float=(1.0 if critical else .69)*(1.+.15*sin(time*2.8))
		canvas.draw_circle(origin-Vector2(0,7),scale*23,Color(1,.3,.026,.1),true,-1,true)
		for i in 6:
			var dt:=fposmod(time*.09+i*.168,1.)
			var plume:=origin+Vector2(5*sin(i+dt*4)+dt*12,-19-46*dt)
			canvas.draw_circle(plume,(7.+dt*13.)*scale,Color(.12,.09,.08,.29*(1.-dt)),true,-1,true)
			if v.enhanced: canvas.draw_line(plume,plume+Vector2(1,-3),Color(1,.72,.12,.95-dt),1.2,true)
		for i in 5:
			var base:=origin+Vector2((i-2)*3.2,0)
			var h:float=(17.+6*sin(time+i*5.1)+5*cos(time*1.75-i*3.6))*scale
			var x:=4.*sin(time*1.7+i)
			for layer in 3:
				var w:=scale*(5.-layer)
				var height:=h*(1.-layer*.27)
				var c:Color=[Color("db3e07ba"),Color("ff850bdc"),Color("ffe054ec")][layer]
				canvas.draw_colored_polygon([base+Vector2(-w,0),base+Vector2(x*.38-w,-height*.4),base+Vector2(x,-height),base+Vector2(x*.38+w,-height*.4),base+Vector2(w,0),base+Vector2(0,w*.55)],c)

var builders:={}
var bars:=[]
var fighters:=0
var labels:=[]
func begin(g):
	builders.clear()
	for p in g.forces.values():
		if p.task=="build" and p.work: builders[p.target]=true
	bars.clear()
	labels.clear()
	fighters=0

func reserve(role:int,pt:Vector2,ratio:float,tone:Color,focus:bool):
	var height:int=preload("res://regiment.gd").HEIGHT[role]
	bars.append([pt-Vector2(0,height+4),ratio,tone,focus])

func finish(v):
	var taken:={}
	for b in bars:
		var width:=37. if b[3] or fighters<7 else 23.
		var h:=3.5 if b[3] else 2.8
		var r:=Rect2(b[0]-Vector2(width*.5,0),Vector2(width,h))
		# Bucket by centre in 48 × 8 bins. Check neighbouring bins on each retry.
		# The widest bar (including padding) fits inside one bin.
		for retry in 4:
			var cell:=Vector2i((r.get_center()/Vector2(48,8)).floor())
			var collides:=false
			for dx in range(-1,2):
				for dy in range(-1,2):
					for other in taken.get(cell+Vector2i(dx,dy),[]):
						if other.intersects(r):
							collides=true
							break
					if collides: break
				if collides: break
			if not collides or retry==3:
				if not taken.has(cell): taken[cell]=[]
				taken[cell].append(r.grow(1.5))
				break
			r.position.y-=6.
		v.surface.draw_rect(r.grow(1.15),Color("151819e8"))
		r.size.x*=b[1]
		v.surface.draw_rect(r,b[2])

func number(at:Vector2) -> bool:
	if fighters<8: return true
	var area:=Rect2(at+Vector2(34,-13),Vector2(34,17))
	if labels.size()>=4 or labels.any(func(r):return r.intersects(area)): return false
	labels.append(area)
	return true

static func action(v,p,foot:Vector2):
	if not v.enhanced: return
	var t:float=v.g.tick+v.elapsed/v.Sim.STEP
	var age:float=t-p.last_strike
	if age<0. or age>2.4: return
	var facing:=Vector2(p.facing).normalized()
	var hand:=foot+facing*19.-Vector2(0,39)
	var side:=facing.orthogonal()
	var phase:=age/2.4
	var fade:=1.-phase
	var canvas=v.surface
	match p.variant:
		1,8:
			# Recoil, taut string, then settle.
			var grip:=hand+facing*(7.-6.*sin(phase*PI))
			var radius:=17.
			canvas.draw_arc(grip,radius,facing.angle()-1.15,facing.angle()+1.15,16,Color(.27,.14,.06,fade),3,true)
			for n in [-1,1]:
				var tip:=grip+facing.rotated(n*1.15)*radius
				canvas.draw_line(tip,grip+facing*(6.-7.*fade),Color(.98,.94,.8,fade),1.,true)
		5:
			var pos:=hand-Vector2(0,12+phase*23)
			canvas.draw_circle(pos,9.,Color(.1,.35,.2,.56*fade))
			for dir in [Vector2.UP,Vector2.LEFT]:
				canvas.draw_line(pos-dir*6,pos+dir*6,Color(.71,1.,.68,fade),3.5,true)
		6:
			var pos:=hand-Vector2(0,18)
			var shade:=Color("ffb798") if p.red else Color("b3eaff")
			for n in 4:
				var dir:=Vector2.from_angle(n*PI*.5+phase*2.)
				canvas.draw_colored_polygon([pos+dir*(14+5*phase),pos+dir.orthogonal()*2.6,pos-dir.orthogonal()*2.6],Color(shade,fade))
		0,3,7,9,10:
			var rad:=facing.angle()-1.2+2.3*smoothstep(0.,1.,phase)
			for i in 8:
				var a:=rad-.12*i
				var tip:=hand+Vector2.from_angle(a)*30.
				canvas.draw_line(tip,hand+Vector2.from_angle(a+.14)*30.,Color(1.,.87,.59,fade*(1.-.12*i)),maxf(.7,3.-.35*i),true)
