extends RefCounted
## Procedural details in the painted world. No physics bodies, timers or RNG.
const Craft=preload("res://craft.gd")

static func puff(v,at:Vector2,radius:Vector2,tint:Color):
	v.surface.draw_texture_rect(v.gait.shade,Rect2(at-radius,radius*2.),false,tint)

static func scaffold(v,b:Rect2,p:float,active:bool,team:int,tint:Color,standing:float):
	var lift:=standing*smoothstep(.015,.31,p)*(1.-smoothstep(.82,.995,p))
	if lift<.01: return
	var s=v.surface
	var scale:=b.size.x/155.
	var foot:=b.position+b.size*Vector2(.88 if not team else .12,.85)
	var side:=-1. if not team else 1.
	var dx:=Vector2(side*scale,0)
	var hat:=foot-Vector2(0,b.size.y*lift*(.65+.17*p))
	var brace:=hat.lerp(foot,.46)
	var size:=3.7*scale
	Craft.beam(s,foot,hat,size,tint)
	Craft.beam(s,foot+dx*22.,brace,size*.72,tint)
	Craft.beam(s,hat+dx*4.,foot+dx*21.,size*.68,tint)
	Craft.beam(s,foot+dx*21.,hat+dx*21.,size*.79,tint)
	for i in 3:
		var plank:=hat.lerp(foot,.12+i*.32)
		Craft.beam(s,plank-dx*4.,plank+dx*26.,size*.7,tint)
	if lift<.23: return
	# The sling travels in repeated hoists, tied to work completed. Stopping
	# construction leaves it suspended at its current position.
	var tip:=hat+dx*(24.+25.*smoothstep(.23,.75,lift))-Vector2(0,lift*7.*scale)
	Craft.beam(s,brace,hat.lerp(tip,.6),size*.83,tint)
	Craft.beam(s,hat-dx*8.,tip,size,tint)
	s.draw_circle(tip,scale*4.,Color("473427"),true,-1,true)
	s.draw_circle(tip,scale*2.4,Color("edb960"),true,-1,true)
	if lift<.55: return
	var cycle:=fposmod(p*3.4,1.)
	var up:=smoothstep(0.,.54,cycle)-smoothstep(.68,1.,cycle)
	var cable:=(.84-.59*up)*lift*b.size.y*.65
	var hook:=tip+Vector2(sin(cycle*TAU*2.)*.047,1.)*cable
	s.draw_line(tip,hook,Color("402818"),scale*2.15,true)
	s.draw_line(tip+dx*.4,hook+dx*.4,Color("eac98b"),scale*.83,true)
	var pallet:=hook+Vector2(0,scale*9.)
	for end in [-1.,1.]:
		s.draw_line(hook,pallet+dx*(12.*end),Color("613d20"),1.45*scale,true)
	if cycle<.63:
		for i in 2:
			var wood:=pallet-Vector2(0,(i*3.+2.)*scale)
			Craft.beam(s,wood-dx*9.,wood+dx*(11.-i*4.),size*.65,tint)
	Craft.beam(s,pallet-dx*13.,pallet+dx*13.,size*.92,tint)
	if active:
		var time:float=v.g.tick*v.Sim.STEP+v.elapsed
		for i in 5:
			var a:=fposmod(time*1.3+i*.19,1.)
			var pos:=foot+dx*(10.+sin(i*4.)*15.*a)-Vector2(0,20.*a*scale)
			puff(v,pos,Vector2(10,7)*scale*(.4+a),Color(.91,.76,.51,.42*(1.-a)))

static func chips(v,b:Rect2,progress:float,phase:float,seed_id:int):
	var root:=b.position+b.size*Vector2(.5+.19*sin(seed_id*7.),.85-.39*progress)
	for i in 7:
		var dir:=Vector2(sin(i*5.4+seed_id),-.74+.4*cos(i*3.8))
		var at:=root+b.size*(dir*.28*phase+Vector2(0,.38*phase*phase))
		var c:=Color("ebbc74" if i%2 else "594238")
		v.surface.draw_line(at,at+dir*(4.+i*.41),Color(c,1.-phase),2.6,true)
	puff(v,root,Vector2(23,16)*(1.+phase),Color(.98,.74,.47,.66*(1.-phase)))

# Roof-relative footholds for each tongue of fire, from the rafters to the door.
const KEEP=[Vector2(.6,.37),Vector2(.24,.53),Vector2(.77,.62),Vector2(.43,.72)]
const SHED=[Vector2(.63,.37),Vector2(.36,.52),Vector2(.7,.68)]
const SPIRE=[Vector2(.5,.32),Vector2(.41,.52),Vector2(.57,.67)]
const HALL=[Vector2(.65,.42),Vector2(.29,.46),Vector2(.52,.68),Vector2(.78,.72)]

# Two vertices per level make a strip even when a small flame curls
# back on itself. Share fixed triangles instead of triangulating at runtime.
static var strip:=PackedInt32Array([0,1,2,1,3,2,2,3,4,3,5,4,4,5,6,5,7,6,6,7,8,7,9,8,
	8,9,10,9,11,10,10,11,12,11,13,12,12,13,14,13,15,14,14,15,16,15,17,16])
const WIDTH=[.27,.81,1.,.78,.58,.51,.32,.14,0.]
const BASE=[Color("ff8423"),Color("ffcb3e"),Color("fffbb6")]
const TIP=[Color("d43407"),Color("ff6613"),Color("ffcf40")]
static func flame(s,at:Vector2,size:float,t:float,alpha:float):
	var h:=size*(.96+.19*sin(t*8.3)+.13*sin(t*15.7))
	var w:=size*(.253+.051*cos(t*8.3))
	for j in 3:
		var path:=PackedVector2Array()
		var colors:=PackedColorArray()
		for i in 9:
			var u:=i*.125
			var curve:=u*(.14+sin(t*6.2-4.*u)*.16+sin(t*10.-7.*u)*.123)
			var half:float=w*WIDTH[i]*(1.+.21*sin(t*11.-12.*u))
			var c:Color=BASE[j].lerp(TIP[j],u)
			c.a=alpha*(.45+.55*smoothstep(0.,.21,u))*(1.-.85*smoothstep(.53,1.,u))
			var center:=at+Vector2(curve*h,(.08-u)*h)
			path.append(center-Vector2(half,0))
			path.append(center+Vector2(half,0))
			colors.append(c)
			colors.append(c)
		RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),strip,path,colors)
		w*=.69
		h*=.66

static func burn(v,b:Rect2,kind:int,id:int,team:int,pose:Vector2,time:float,fall:=0.):
	var points:=KEEP if kind==0 else (HALL if kind==2 else SHED)
	if kind==1 and id in [2,6,7,8,16]: points=SPIRE
	var damage:=pose.y
	var fade:=1.-smoothstep(.20,.81,fall)
	if fade<=0.: return
	var size:=b.size.y*(.18+.108*damage)
	var shrink:=1.-smoothstep(.03,.68,fall)
	for n in points.size():
		var smoke:=smoothstep(.14+n*.179,.43+n*.16,damage)
		if smoke<=0.: break
		var pt:Vector2=points[n]
		if team and points!=SPIRE: pt.x=1.-pt.x
		pt.y=maxf(pt.y,.85-.56*pose.x)
		pt.y=lerpf(.89,pt.y,shrink)
		var root:=b.position+b.size*pt
		var t:=time+n*3.13+fposmod(b.position.x*.461,7.)
		var strength:=smoothstep(.37+n*.137,.64+n*.117,damage)
		var h:=size*(.55+.55*strength)*(.63+.37*pose.x)
		for i in 6:
			var u:=fposmod(t*.57+i/6.,1.)
			var drift:=u*u*(.7+.15*sin(t*2.+u*4.))+.14*sin(i*4.+t*1.8)
			var pos:=root+Vector2(drift,-u*1.94-.31*strength)*h
			var r:=h*(.18+.50*u)
			var soot:=Color("534339").lerp(Color("252126"),strength*.87)
			puff(v,pos,Vector2(r,r*.94),Color(soot,smoke*fade*.70*(1.-u*u)))
		if strength<.01: continue
		var light:=strength*fade
		puff(v,root-Vector2(0,h*.21),Vector2(.86,.89)*h,Color(1.,.26,.018,light*(.54+.09*sin(t*11.))))
		for j in [-1.,1.]:
			var heel:=root+Vector2(j*h*(.18+.061*sin(j+t*4.3)),h*(.05+j*.04))
			flame(v.surface,heel,h*(.63+.23*sin(t*9.+j*2.))*strength,t*1.27+j,light*.84)
		flame(v.surface,root,h*strength,t,light)
		for i in 4:
			var u:=fposmod(t*.88+i*.23,1.)
			var pos:=root+Vector2(sin(i*3.8+u*5.)*.24+.33*u,-1.45*u)*h
			v.surface.draw_line(pos,pos+Vector2(1,-3),Color(1.,.75,.23,light*(1.-u*u)),1.65,true)

# Neighbouring pieces share their original UV edges. Lower supports buckle
# first, then the eaves and ridge pitch inwards and strike the rubble.
static func joint(col:int,row:int,seed_id:int)->Vector2:
	var x:=col*.25
	var y:=row/3.
	if col>0 and col<4: x+=.07*sin(col*43.+row*6.9+seed_id)
	if row>0 and row<3: y+=.093*cos(col*5.+row*2.7+seed_id)
	return Vector2(x,y)

static func collapse(v,part,height:float,seconds:float,seed_id:int,tint:Color):
	var b:Rect2=part.box
	for row in range(2,-1,-1):
		for col in 4:
			var points:=PackedVector2Array([joint(col,row,seed_id),joint(col+1,row,seed_id),
				joint(col+1,row+1,seed_id),joint(col,row+1,seed_id)])
			var center:=Vector2.ZERO
			var uv:=PackedVector2Array()
			var max_y:=0.
			for i in 4:
				points[i].y=1.-(1.-points[i].y)*height
				uv.append((part.src.position+part.src.size*points[i])/part.tex.get_size())
				points[i]=b.position+b.size*points[i]
				center+=points[i]*.25
				max_y=maxf(max_y,points[i].y)
			var rand_phase:=float(seed_id+row*19+col*3)
			var t:=maxf(0.,seconds-.092*(2-row)-.059*(1.+sin(rand_phase*7.)))
			var fall:=maxf(0.,b.end.y-max_y)
			var hit:=sqrt(fall/(b.size.y*2.95))
			var after:=maxf(t-hit,0.)
			var visibility:=1.-smoothstep(.04,.33,after)
			if visibility<=0.: continue
			var shift:=Vector2((1.5-col)*.097+.21*cos(rand_phase*4.),0)*minf(t,.6)*b.size.x
			shift.y=minf(fall,b.size.y*2.95*t*t)-b.size.y*.047*maxf(0.,sin(minf(after*17.,PI)))
			var angle:=sin(rand_phase*4.65)*minf(1.,(t*t*2.4+after*2.2))
			var low:=0.
			for i in 4:
				points[i]=center+(points[i]-center).rotated(angle)+shift
				low=maxf(low,points[i].y)
			if low>b.end.y:
				for i in 4: points[i].y-=low-b.end.y
			var shade:=1.-.58*smoothstep(0.,.48,t)
			v.surface.draw_polygon(points,[tint*Color(shade,shade,shade,visibility)],uv,part.tex)

static func dust(v,b:Rect2,t:float,progress:float,seed_id:int,hot:bool):
	var scale:=b.size.x/160.*(.57+.43*progress)
	for i in 16:
		var u:=clampf((t-.19-.035*i)/1.18,0.,1.)
		if u<=0. or u>=1.: continue
		var x:=sin(seed_id+i*5.3)
		var center:=b.position+b.size*Vector2(.5+x*(.24+.34*u),.91-.19*u)
		center+=Vector2(6.*cos(i+u*2.),-17.*u*(1.+sin(i*2.)))*scale
		var r:=(8.+28.*sqrt(u))*scale
		var c:=Color("58483c").lerp(Color("dcc09a"),.42+.32*x)
		puff(v,center,Vector2(r*1.19,r),Color(c,.61*(1.-u*u)*smoothstep(0.,.12,u)))
	for j in 21:
		var age:=t-.19-j*.026
		if age<0. or age>=1.45: continue
		var d:=sin(seed_id*1.7+j*4.6)
		var range_x:=d*(.25+.33*(1.-exp(-age*3.6)))
		var flight:=.39+.18*cos(j*8.)
		var y:=maxf(0.,age*(flight-age)*3.7)
		if age>flight: y=maxf(0.,(age-flight)*(flight*1.32-age)*3.)
		var at:=b.position+b.size*Vector2(.5+range_x,.91+.07*sin(j*3.)-y*(.42+.58*progress))
		var a:=1.-smoothstep(.66,1.45,age)
		var angle:=d*(1.+minf(age,flight*1.3)*9.)
		var length:=scale*(1.4+absf(d)*2.3)
		if hot and j%5==0:
			puff(v,at,Vector2.ONE*length*2.,Color(1.,.24,.03,.73*a))
		if j%3==1:
			var tip:=Vector2(length*1.7,0).rotated(angle)
			Craft.beam(v.surface,at-tip,at+tip,scale*1.6,Color(1.,.92,.81,a))
		else:
			var axis:=Vector2(length,0).rotated(angle)
			var perp:=axis.orthogonal()*.87
			var chip:=PackedVector2Array([at-axis,at-perp,at+axis,at+axis*.52+perp,at+perp*.77-axis*.61])
			v.surface.draw_colored_polygon(chip,Color(.25,.20,.17,a))
			var facet:=PackedVector2Array([at-axis,at-perp,at+axis,at+perp*.32])
			var tone:=Color("c7ab84" if j%2 else "a19a91")
			v.surface.draw_colored_polygon(facet,Color(tone,a))
