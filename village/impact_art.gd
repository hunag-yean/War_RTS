extends RefCounted
## Short, deterministic bursts. Age is in simulation seconds, including the
## remainder of the frame that resolved the hit. A miss only disturbs terrain.
const P=preload("res://projectile_art.gd")
const ASH=Color("655347")
const HOT=Color("fff4b2")

static func lifetime(weapon:int,connected:bool)->float:
	if weapon==P.STONE: return .88
	if weapon in [P.MAGE,P.PRIEST]: return .54
	return .30 if connected else .23

static func paint(fx,hit:Dictionary):
	var center:Vector2=hit.at
	var axis:=Vector2.from_angle(hit.heading)
	var time:float=hit.age
	var hue:Color=hit.color
	var seed_id:float=hit.seed_id
	match hit.weapon:
		P.STONE: blast(fx,center,axis,hue,time,seed_id,hit.building,hit.airborne)
		P.MAGE,P.PRIEST: spell(fx,center,hue,time,seed_id,hit.weapon==P.MAGE,hit.airborne)
		_: arrow(fx,center,axis,hue,time,seed_id,hit)

# The last subpixel frames of a spinning facet can lose precision during
# automatic polygon triangulation, especially near the far edge of the map.
static var facets:=PackedInt32Array([0,1,2,0,2,3])
static func facet(fx,c:Vector2,along:Vector2,across:Vector2,tint:Color):
	var xy:=PackedVector2Array([c-along,c+across,c+along,c-across])
	RenderingServer.canvas_item_add_triangle_array(fx.get_canvas_item(),facets,xy,PackedColorArray([tint]))

static func flare(fx,center:Vector2,axis:Vector2,r:float,hue:Color,energy:float):
	if energy<=.001: return
	P.glow(fx,fx.glow,center,Vector2.ONE*r*1.65,hue,energy*.84)
	for i in 2:
		var a:=axis.rotated(i*PI*.5)
		var w:=a.orthogonal()*r*.093
		var d:=a*r*(.66 if i else 1.)
		facet(fx,center,d,w,Color(HOT,energy))
	fx.draw_circle(center,energy*r*.25,Color(Color.WHITE,energy),true,-1,true)

# Stroke ends follow the incoming direction. Reverse a few sparks to show
# the arrowhead glancing off a hard surface, then let gravity take over.
static func sparks(fx,c:Vector2,axis:Vector2,t:float,key:float,count:int,reach:float,spread:float,color:Color):
	if t>=1.: return
	for j in count:
		var theta:=key+float(j)*2.4
		var ray:=axis.rotated(sin(theta)*spread)
		if j%4==0: ray=-ray
		var speed:=reach*(.48+.5*absf(sin(theta*1.7)))
		var distance:=speed*(1.-pow(1.-t,2.))
		var tip:=c+ray*distance+Vector2(0,reach*(.68*t*t-.31*t))
		var trail:=ray*speed*(.08+.26*(1.-t))+Vector2(0,reach*.13*t)
		fx.draw_line(tip-trail,tip,Color(color,1.-t),1.9,true)
		if j%2: fx.draw_line(tip-trail*.47,tip,Color(HOT,1.-t*t),1.15,true)

static func arrow(fx,c:Vector2,axis:Vector2,hue:Color,time:float,key:float,hit:Dictionary):
	var t:float=time/hit.span
	if not hit.connected:
		P.glow(fx,fx.glow,c-Vector2(0,t*6.),Vector2(14,7)*(.65+t),Color("b69c67"),.56*(1.-t))
		fx.draw_line(c,c-axis*13.-Vector2(0,5),Color(.29,.21,.1,1.-t),2.,true)
		return
	var wood:bool=hit.building
	var bolt:bool=hit.weapon!=P.BOW
	var color:=Color("ffb855") if wood else hue.lerp(Color.WHITE,.44)
	var reach:=31. if bolt or wood else 22.
	flare(fx,c,axis.rotated(.8),reach*(.62+.37*t),color,1.-smoothstep(.012,.135,time))
	sparks(fx,c,axis,t,key,9 if bolt or wood else 6,reach,1.35,color)
	if wood:
		for i in 4:
			var d:=axis.rotated(i*1.61+key)
			var at:=c+d*23.*t+Vector2(0,32.*t*t-15.*t)
			fx.draw_line(at,at+d.rotated(4.*t)*6.,Color(.68,.41,.19,1.-t),2.6,true)

# Broken wave fronts sit on the floor plane. Keep the air clear above the
# impact for the target silhouette and its life bar.
static func wave(fx,c:Vector2,t:float,r:float,hue:Color,seed_id:float):
	if t>=1.: return
	var size:=Vector2(1.,.39)*r*(.14+.86*(1.-pow(1.-t,3.)))
	for j in 5:
		var pts:=PackedVector2Array()
		var start:=TAU*j/5.+seed_id
		for k in 8:
			var a:=start+k*.139
			pts.append(c+Vector2.from_angle(a)*size*(1.+.037*sin(a*7.+seed_id)))
		fx.draw_polyline(pts,Color(hue,.72*(1.-t)),1.+2.1*(1.-t),true)

static func spell(fx,c:Vector2,hue:Color,time:float,key:float,mage:bool,flying:bool):
	var t:=time/.54
	var r:=52. if mage else 35.
	var cool:=hue.lerp(Color.WHITE,.63)
	if not flying: wave(fx,c+Vector2(0,11),time/.36,r,hue,key)
	var power:=1.-smoothstep(.012,.14,time)
	flare(fx,c,Vector2.from_angle(key+time*2.),r*.53,hue,power)
	for j in (10 if mage else 7):
		var dir:=Vector2.from_angle(j*2.4+key+.44*t)
		var d:=r*(.65+.30*sin(key+j*4.77))*(1.-pow(1.-t,4.))
		var at:=c+dir*d-Vector2(0,19.*t*t)
		var axis:=dir.rotated(.51*t)
		var scale:=(1.-t)*(.74+.24*sin(j*3.91))
		var long_edge:=axis*scale*12.
		var wide_edge:=axis.orthogonal()*scale*3.
		if scale<.04: continue
		facet(fx,at,long_edge,wide_edge,Color(hue,1.-t))
		fx.draw_line(at-long_edge*.62,at+long_edge,Color(cool,1.-t*t),1.4,true)
		P.glow(fx,fx.glow,at,Vector2.ONE*8.,hue,.56*(1.-t))

static func blast(fx,c:Vector2,axis:Vector2,hue:Color,time:float,key:float,building:bool,flying:bool):
	var t:=time/.88
	var r:=64. if building else 50.
	if not flying: wave(fx,c+Vector2(0,17.),time/.44,r*1.24,Color("e3b273"),key)
	# The initial flash breaks into incandescent lobes, cooling into smoke
	# at different rates. The underlying unit is visible during the tail.
	for j in 8:
		var u:=clampf((time-.012*j)/(.74+.05*cos(j)),0.,1.)
		if u<=0. or u>=1.: continue
		var a:=j*2.4+key
		var lift:=Vector2(9.*u,-r*u*(.5+.33*cos(a)))
		var at:=c+Vector2.from_angle(a)*r*(.06+.46*sqrt(u))+lift
		var size:=Vector2(1.,.91)*r*(.18+.34*sqrt(u))
		P.glow(fx,fx.glow,at,size,ASH,.73*sin(PI*sqrt(u)))
		var heat:=1.-smoothstep(.065,.47,u)
		if heat>.01:
			P.glow(fx,fx.glow,at,size*1.45,Color("f35012"),.87*heat)
			P.glow(fx,fx.glow,at,size*.95,hue,.95*heat)
			P.glow(fx,fx.glow,at,size*.64,HOT,.97*heat)
	flare(fx,c,axis.rotated(.92),r*.70,hue,1.-smoothstep(.022,.155,time))
	sparks(fx,c,axis,time/.40,key,13,r*1.15,2.65,Color("ff9c35"))
	for i in 12:
		var d:=Vector2.from_angle(i*2.4+key)
		var u:=time/(.48+.18*sin(i*4.2))
		if u>1.: continue
		var travel:=d*r*(.82+.23*cos(i))+axis*12.
		travel.y*=.41
		var at:=c+travel*u+Vector2(0,26.*u-r*(2.8+.72*cos(i))*u*(1.-u))
		var a:=Vector2.from_angle(i+u*8.)*(3.8-1.7*t)
		var b:=a.orthogonal()*.7
		var alpha:=1.-smoothstep(.63,1.,u)
		fx.draw_colored_polygon([at-a,at+b,at+a*.62,at-b],Color(.23,.17,.15,alpha))
		fx.draw_colored_polygon([at-a,at+b,at+a*.62],Color(Color("ffbe65") if i%3==0 else Color("b3a696"),alpha))
