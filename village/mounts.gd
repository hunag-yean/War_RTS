extends RefCounted
## Hoof contacts use world space. The two diagonal pairs trade load each step.
## The mammoth carries weight longer, with a shorter swing than a horse.
const R=preload("res://regiment.gd")
const Pose=preload("res://joint_motion.gd")
const Motion=preload("res://motion.gd")
const Gait=preload("res://march.gd")
const SKINS=[
	# coat, shadow, fetlock, shoe, shoulder height, leg separation
	["815335","452d24","b68a57","362720",19.,19.],
	["74665f","413631","a79882","3d3026",16.,21.],
	["c8bba7","675b4e","e2d5bd","5a4937",20.,20.],
	["766050","392c24","ac8b6b","43312a",21.,21.]]
# Lower edges of barding, tail, axe and tusks. Each pair is in thousandths
# of the source crop. The feet underneath are independent of the rider.
const HEM=[
	[[0,743,410,835,730,758,1000,717],[0,760,206,735,404,780,646,818,900,647],[0,833,143,864,253,748,466,810,746,773,928,665],[0,863,175,857,270,697,490,810,680,732,898,706],[0,740,360,677,488,877,569,690,893,750]],
	[[0,769,545,819,803,717],[0,778,437,739,673,825,973,763],[0,836,292,742,492,814,677,735,943,765],[0,850,236,876,323,766,640,812,955,729],[0,722,360,778,300,953,479,814,809,753]],
	[[0,756,512,829,775,693],[0,712,416,817,722,716,950,739],[0,869,201,787,463,722,668,742,960,700],[0,872,306,715,602,791,843,659],[0,764,404,691,445,950,607,814,801,711]],
	[[0,862,334,852,501,928,628,832,985,842],[0,699,487,753,527,864,862,812,995,656],[0,709,285,665,420,786,564,646,697,776,996,739],[0,742,175,696,349,756,711,654,881,738],[0,721,404,740,472,878,581,716,859,706]]]
# Axle centres and rim radii in source pixels, by facing.
const WHEELS=[
	[[[54,198,13,39],[192,198,13,39]],[[51,143,24,41],[100,205,28,34]],[[64,182,34,34],[190,198,30,30]],[[128,191,33,36],[209,156,21,31]],[[52,190,12,39],[197,190,12,39]]],
	[[[38,178,12,34],[201,178,12,34]],[[29,147,19,29],[85,183,23,31]],[[55,169,28,31],[159,175,27,29]],[[132,173,21,33],[211,159,17,26]],[[30,165,12,30],[185,165,12,30]]]]

static func cart(v,p,pt:Vector2,tint:Color,army:int,col:int,dir:float):
	var src:=R.region(army,4,col)
	var tex:=R.sheet(R.SETS[army][4])
	var scale:float=R.HEIGHT[4]/src.size.y
	var rect:=Rect2(pt-src.size*Vector2(.5,.96)*scale,src.size*scale*Vector2(dir,1))
	var fire:float=v.g.tick+v.elapsed/v.Sim.STEP-p.last_strike
	var recoil:=Pose.pulse(fire,.25,1.35)-.17*Pose.pulse(fire-.84,.54,1.22)
	var facing:=Vector2(p.facing).normalized()
	var damage:Vector4=v.gait.reactions.response(v,p)
	rect.position.x+=damage.w-facing.x*recoil*4.
	v.gait.draw(v,p,tex,rect,src,tint,R.SETS[army][4],R.ROW[army][4],col)
	var mark:Vector4i=v.gait.MARKS[R.SETS[army][4]][R.ROW[army][4]][col]
	var anchor:=Vector2(rect.position.x+(absf(rect.size.x) if dir<0 else 0.),pt.y+1.-maxi(mark.y,mark.w)*scale)
	var axis:=Vector2.RIGHT if col==2 else (Vector2.DOWN if col in [0,4] else Vector2(.8,.6*dir if col==1 else -.6*dir))
	var travel:=(pt-facing*recoil*4.).dot(axis)
	var s=v.surface
	for wheel in WHEELS[army][col]:
		var center:=anchor+Vector2(wheel[0]*dir,wheel[1])*scale
		var radius:=Vector2(wheel[2],wheel[3])*scale
		if col in [0,4]:
			for n in 4:
				var f:=fposmod(travel*.06+n*.25,1.)*2.-1.
				var c:=center+Vector2(0,radius.y*f)
				s.draw_line(c-Vector2(radius.x*.77,0),c+Vector2(radius.x*.77,0),Color("241d1a8f")*tint,1.3,true)
		else:
			var angle:=travel/radius.y
			s.draw_circle(center,radius.x*.72,Color("352217d4")*tint)
			for n in 8:
				var end:=center+Vector2.from_angle(angle+n*PI/4)*radius*.77
				s.draw_line(center,end,Color("51311f")*tint,2.7,true)
				s.draw_line(center-Vector2(0,.65),end-Vector2(0,.65),Color("b67f43")*tint,1.35,true)
			s.draw_circle(center,radius.x*.32,Color("201a19")*tint)
			s.draw_circle(center,radius.x*.24,Color("847469")*tint)
			s.draw_circle(center-Vector2(.6,.6),1.,Color("ebc18c")*tint)
	braces(v,p,pt,tint)
	if recoil>0. and v.enhanced:
		var release:=pt+facing*25.-Vector2(0,47.)
		s.draw_circle(release,6.*recoil,Color(1,.69,.24,recoil*.65))

static func braces(v,p,pt:Vector2,tint:Color):
	var s=v.surface
	if p.deployed:
		var extension:=smoothstep(0.,1.,1.-(p.deployed-v.g.tick-v.elapsed/v.Sim.STEP)/4.)
		for side in [-1,1]:
			var end:=pt+Vector2(20*side,-4).lerp(Vector2(35*side,0),extension)
			s.draw_line(pt+Vector2(17*side,-18),end,Color("452f21")*tint,6,true)
			s.draw_line(pt+Vector2(17*side,-19),end,Color("bb9056")*tint,3,true)
			s.draw_line(end-Vector2(4,0),end+Vector2(4,0),Color("303037")*tint,4,true)

const BOOTS=[Rect2(539,944,32,41),Rect2(620,1196,52,46),Rect2(657,184,26,57),Rect2(505,929,55,51)]
static func limb(v,hip:Vector2,sole:Vector2,lift:float,kind:int,d:Vector2,front:int,tint:Color):
	var palette:Array=SKINS[kind]
	var s=v.surface
	var width:float=[6.9,8.1,7.,14.3][kind]
	var hoof:=sole-Vector2(0,2.+lift)
	var hock:=hip.lerp(hoof,.51)+Vector2(d.x,-d.y*.15)*front*(1.6+lift*.64)
	var skin:Texture2D=[R.RANKS,R.FANG,R.ELITE,R.ELITE][kind]
	var band:Rect2=BOOTS[kind]
	var toe:=hoof+Vector2(d.x*1.6,2.)
	var dir:=1. if d.x>=0 else -1.
	# The shoulder overlaps the breastplate. Taper down to the fetlock.
	var normal:=(hock-hip).orthogonal().normalized()*width
	s.draw_circle(hip,width*.8,Color(palette[1])*tint)
	s.draw_colored_polygon([hip-normal*.79,hip+normal*.79,hock+normal*.47,hock-normal*.47],Color(palette[1])*tint)
	s.draw_line(hip,hock,Color(palette[0])*tint,width*.82,true)
	s.draw_line(hip-normal*.28,hock-normal*.28,Color(palette[2])*tint,width*.14,true)
	s.draw_circle(hock,width*.47,Color(palette[1])*tint)
	var uv:=PackedVector2Array()
	var foot:=PackedVector2Array()
	var top:=hock.lerp(hip,.40)
	top.y=minf(top.y,toe.y-6.)
	for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		uv.append((band.position+q*band.size)/skin.get_size())
		foot.append(top.lerp(toe,q.y)+Vector2((q.x-.5)*dir*width*1.42,0))
	s.draw_polygon(foot,[tint],uv,skin)

static func draw(v,p,at:Vector2,tint:Color)->bool:
	var army:=int(p.red!=v.g.rules.clan)
	var heading:Vector2i=v.gait.stride(v,p)
	var moving:=heading!=Vector2i.ZERO
	if not moving: heading=p.facing
	var col:=Motion.direction_column(heading)
	var sign_x:=-1. if heading.x<0 else 1.
	if p.variant==4:
		cart(v,p,at,tint,army,col,sign_x)
		return true
	if not moving: return false
	var kind:int=army if p.variant==3 else (2 if p.variant==7 else 3)
	var kit:Array=SKINS[kind]
	var src:=R.region(army,p.variant,col)
	var tex:=R.sheet(R.SETS[army][p.variant])
	var scale:float=R.HEIGHT[p.variant]/src.size.y
	var delta:Vector2=Vector2(heading)*v.CELL
	var d:=delta.normalized()
	var span:=maxi(absi(heading.x),absi(heading.y))
	var u:float=v.gait.phase(v,p)*span
	var f:=fposmod(u,1.)
	var step:=posmod(roundi(at.dot(d)/delta.length()*span-f)+p.id,2)
	var start:=at-delta*f/span
	var k:float=kit[4]+[6.,11.,7.,14.][kind]
	var beat:=PI*(step+f)
	var load:=cos(beat)
	var bob:=pow(sin(PI*f),2.)*(1.35 if kind==3 else 3.1)
	var shoulder:=sin(TAU*f-.41)*(1.3 if kind==3 else .86)
	var rect:=Rect2(at-Vector2(src.size.x*.5,src.size.y*.95)*scale+Vector2(0,1.-bob),src.size*scale*Vector2(sign_x,1.))
	v.gait.cast(v,tex,rect,src,at,1.23)
	var legs:=[]
	for fore in [-1,1]:
		for side in [-1,1]:
			var loaded:bool=(fore==side)==bool(step)
			var offset:Vector2=Vector2(d.x,d.y*.48)*float(kit[5])*fore+Vector2(-d.y*9.,d.x*4.5)*side
			var foot:=Gait.ground(start,delta/span,f,loaded)+offset
			var lift:=0. if loaded else Gait.foot_lift(f)*(.53 if kind==3 else .94)
			var joint:=at+offset*.78-Vector2(0,k+bob+fore*shoulder+side*load*.85)
			v.gait.contact(v.surface,foot,1.-.10*lift,.78 if kind!=3 else 1.06)
			legs.append([joint,foot,lift,fore,offset.y])
	legs.sort_custom(func(a,b):return a[4]<b[4])
	for leg in legs:
		limb(v,leg[0],leg[1],leg[2],kind,d,leg[3],tint*(Color("b5ac9f") if leg[4]<0 else Color.WHITE))
	var key:=kind*5+col
	if not v.gait.saddles.has(key):
		v.gait.saddles[key]=Saddle.new(HEM[kind][col],src,tex.get_size())
	var saddle:Saddle=v.gait.saddles[key]
	var points:=saddle.pose(beat,Vector2(absf(d.x),d.y),kind==3,v.gait.reactions.response(v,p),sign_x)
	var origin:=rect.position+Vector2(absf(rect.size.x) if sign_x<0 else 0.,0.)
	var frame:=Transform2D(0.,rect.size,0.,origin)
	points=frame*points
	v.gait.reactions.remember(p.id,v.g.tick,at,[tex,saddle.indices,saddle.uvs,points,null,[legs,d,kind]])
	RenderingServer.canvas_item_add_triangle_array(v.surface.get_canvas_item(),saddle.indices,points,PackedColorArray([tint]),saddle.uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	return true

# Rider and mount share a saddle point. Let the rider absorb the trot at
# the waist while the mount nods on contact. Preserve the original hem.
class Saddle:
	var rest:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()

	func _init(edge:Array,src:Rect2,atlas:Vector2):
		var hull:=PackedVector2Array([Vector2.ZERO,Vector2(1,0),Vector2(1,edge.back()*.001)])
		for i in range(edge.size()-2,-1,-2):
			var pt:=Vector2(edge[i],edge[i+1])*.001
			if pt!=hull[-1]: hull.append(pt)
		var cols:=[0.,.24,.44,.59,.74,1.]
		var rows:=[0.,.19,.32,.47,.6,1.]
		var shared:={}
		for x in cols.size()-1:
			for y in rows.size()-1:
				var box:=PackedVector2Array([Vector2(cols[x],rows[y]),Vector2(cols[x+1],rows[y]),Vector2(cols[x+1],rows[y+1]),Vector2(cols[x],rows[y+1])])
				for piece in Geometry2D.intersect_polygons(hull,box):
					for i in Geometry2D.triangulate_polygon(piece):
						var pt:Vector2=piece[i]
						if not shared.has(pt):
							shared[pt]=rest.size()
							rest.append(pt)
							uvs.append((src.position+pt*src.size)/atlas)
						indices.append(shared[pt])

	func pose(beat:float,d:Vector2,heavy:bool,hit:=Vector4.ZERO,mirror:=1.)->PackedVector2Array:
		var roll:=sin(beat-.44)
		var rise:=sin(beat*2.-.75)
		var strength:=.53 if heavy else 1.
		var seat:=Vector2(.47,.43)
		var lean:=strength*(.084*d.x*rise+.068*d.y*roll)
		var spine:=Transform2D(lean+hit.x*mirror,seat+Vector2(.012*roll*d.y,.014*rise)*strength+Vector2(hit.w*mirror,hit.y)*.01)
		var nod:=Transform2D(-.067*rise+hit.z*mirror,Vector2(.60,.54))
		var points:=rest.duplicate()
		for i in rest.size():
			var pt:=rest[i]
			var rider:=1.-smoothstep(.20,.51,pt.y)
			var head:=smoothstep(.56,.82,pt.x)*smoothstep(.21,.43,pt.y)*d.x
			var q:=pt.lerp(spine*(pt-seat),rider)
			q=q.lerp(nod*(pt-Vector2(.60,.54)),head)
			q.y+=.014*(pt.x-.5)*sin(beat*2.)-.011*rise*d.y*(1.-rider)
			points[i]=q
		return points
