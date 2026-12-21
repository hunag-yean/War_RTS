extends RefCounted
## One sampled trajectory, shared by the floor shadow and the foreground pass.
## No timers or particles survive a save. Release is driven by the attack rig.
const Sim=preload("res://settlement.gd")
const CELL=Vector2(32,24)
const BOW=1
const STONE=4
const PRIEST=5
const MAGE=6
const BOLT=8
const AIR=Sim.Corps.AIR
var role:int
var clan:bool
var start:Vector2
var end:Vector2
var ground:Vector2
var tip:Vector2
var heading:Vector2
var rise:float
var u:float
var spin:float
var hue:Color
var bright:Color

static func height(kind:int,airborne:bool,connected:bool)->float:
	if not connected: return 1.
	if airborne: return 77.
	if kind==Sim.HALL: return 62.
	if kind<=Sim.BARRACKS: return 43.
	return 24. if kind==Sim.WORKER else 29.

static func palette(weapon:int,fang:bool)->Color:
	match weapon:
		STONE: return Color("ff5d19" if fang else "ffb543")
		MAGE: return Color("ff521d" if fang else "49ceff")
		PRIEST: return Color("d080ff" if fang else "ffe391")
		_: return Color("ef4f28" if fang else "429df2")

func point(f:float)->Vector2:
	return start.lerp(end,f)-Vector2(0,4.*rise*f*(1.-f))

func tangent(f:float)->Vector2:
	var vel:=end-start-Vector2(0,4.*rise*(1.-2.*f))
	return vel.normalized() if vel.length_squared()>.001 else Vector2.DOWN

func sample(v,shot:Array,view:Rect2)->bool:
	role=shot[7]
	clan=shot[4]!=v.g.rules.clan
	var age:float=v.g.tick+v.elapsed/Sim.STEP-shot[2]
	var muzzle:Vector3=v.gait.combat.flight(v,shot) if v.gait.active(v) else Vector3.ZERO
	# Older saves may have a single-tick shot and no attack rig.
	var release:=minf(muzzle.z,shot[3]-.05)
	if age<release: return false
	u=clampf((age-release)/(shot[3]-release),0.,1.)
	var base:Vector2=v.loc(shot[0])
	start=base+Vector2(muzzle.x,muzzle.y) if muzzle.z>0. else base-Vector2(0,74 if role==AIR else (53 if role==STONE else 36))
	var victim:Sim.Piece=v.g.forces.get(shot[5])
	var tracked:bool=victim!=null and victim.near(shot[1])<=shot[3] and v.g.seen(victim)
	var destination:Vector2=v.loc(shot[1])
	if tracked and victim.kind<=Sim.BARRACKS:
		# A tower's legal footprint extends well beyond the painted balcony.
		destination=v.loc(victim.area.get_center())
	elif tracked and victim.kind>=Sim.WORKER:
		# Resolve_shots runs before a unit takes its next step.
		destination=v.gait.position(v,victim) if v.gait.active(v) else v.loc(victim.prev).lerp(v.loc(victim.at),v.elapsed/Sim.STEP)
	end=destination-Vector2(0,height(victim.kind if tracked else Sim.GUARD,tracked and victim.flying(),tracked))
	ground=base.lerp(destination,u)
	if not v.g.sight.visible(v.tile(ground)): return false
	var distance:=base.distance_to(destination)
	if role==STONE: rise=clampf(distance*.34,39.,89.)
	elif role in [PRIEST,MAGE]: rise=minf(distance*.07,13.)
	else: rise=minf(distance*(.075 if role==BOW else .034),16.)
	tip=point(u)
	if not view.has_point(tip): return false
	heading=tangent(u)
	spin=age*1.73+shot[2]*.53+shot[0].x
	hue=palette(role,clan)
	bright=hue.lerp(Color.WHITE,.69)
	return true

func shadow(v):
	var altitude:=maxf(0.,ground.y-tip.y)
	if role==STONE:
		v.gait.soft(v.surface,ground,Vector2(12,6)*(1.+altitude*.004),.45/(1.+altitude*.012))
	elif role in [MAGE,PRIEST]:
		glow(v.surface,v.gait.shade,ground,Vector2(24,11),hue,.23/(1.+altitude*.01))
	else:
		var axis:=(end-start).normalized()*6.
		v.surface.draw_line(ground-axis,ground+axis,Color(.08,.05,.03,.23),1.35,true)

static func glow(s,texture:Texture2D,at:Vector2,r:Vector2,color:Color,energy:float):
	s.draw_texture_rect(texture,Rect2(at-r,2.*r),false,Color(color,energy))

# Ribbon samples are real earlier points on the parabola. With a single
# triangle strip per strand there are no seams or stacked round end caps.
func ribbon(s,width:float,length:float,color:Color,energy:float,twist:=0.,phase:=0.):
	var span:=minf(u,length/maxf(1.,start.distance_to(end)))
	if span<.002: return
	var xy:=PackedVector2Array()
	var colors:=PackedColorArray()
	var ids:=PackedInt32Array()
	for i in 13:
		var f:=i/12.
		var at:=u-span*f
		var normal:=tangent(at).orthogonal()
		var center:=point(at)+normal*twist*sin(phase+f*8.)*sin(f*PI)
		var edge:=normal*(width*(1.-f)+.06)
		xy.append(center+edge)
		xy.append(center-edge)
		var tint:=Color(color,energy*(1.-f)*(1.-f))
		colors.append(tint)
		colors.append(tint)
		if i>0:
			var j:=i*2
			ids.append_array(PackedInt32Array([j-2,j-1,j,j-1,j+1,j]))
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),ids,xy,colors)

func draw(v):
	var s=v.surface
	if not v.enhanced or v.atlas:
		if role in [BOW,BOLT,AIR]: arrow(s,false)
		else:
			s.draw_circle(tip,6.,hue)
			s.draw_circle(tip,4.,Color("403931") if role==STONE else Color.WHITE)
		return
	if u<.20:
		var size:=Vector2.ONE*(23. if role in [PRIEST,MAGE,STONE] else 11.)
		glow(s,v.gait.shade,start,size,bright,.62*(1.-u*5.))
	match role:
		STONE: stone(v)
		MAGE,PRIEST: spell(v)
		_: arrow(s,true)

func arrow(s,streak:bool):
	var bolt:=role==BOLT or role==AIR
	var side:=heading.orthogonal()
	var tail:=tip-heading*(17. if bolt else 24.)
	var neck:=tip-heading*7.
	var width:=3.35 if bolt else 2.55
	if streak:
		ribbon(s,2.9,58.,bright,.38)
		ribbon(s,.87,67.,Color("fff2cb"),.68)
	s.draw_line(tail,neck,Color("211817"),4. if bolt else 3.,true)
	s.draw_line(tail,neck,Color("deb277"),1.65 if bolt else 1.3,true)
	for sign_y in [-1.,1.]:
		var wing:Vector2=side*sign_y*width
		s.draw_colored_polygon([tail+heading*7.,tail,tail-heading*2.+wing,tail+heading*3.+wing],hue)
		var fin:=neck+wing
		s.draw_colored_polygon([tip,fin,neck+heading*1.46],Color("fff7ce") if sign_y>0. else Color("7589a2"))
		s.draw_line(tip,fin,Color("332b27"),.82,true)
	s.draw_line(tip,neck,Color("f7f5e6"),1.,true)

func spell(v):
	var s=v.surface
	var radius:=8.4 if role==MAGE else 6.5
	ribbon(s,radius*1.4,75.,hue,.56)
	for sign_y in [-1.,1.]:
		ribbon(s,2.75,80.,hue,.84,sign_y*7.2,spin*1.6)
		ribbon(s,1.1,68.,bright,.92,sign_y*7.2,spin*1.6)
	var side:=heading.orthogonal()
	for i in 6:
		var f:=fposmod(u*2.2+i*.163,1.)
		var at:=u-f*.39
		if at<=0.: continue
		var p:=point(at)+side*(f*sin(i*6.83+spin)*17.)
		s.draw_line(p,p+heading*(3.+f*2.),Color(bright,1.-f),1.8,true)
	glow(s,v.gait.shade,tip,Vector2.ONE*radius*3.1,hue,.58)
	for i in 5:
		var angle:=spin+i*TAU/5.
		var a:=tip+Vector2.from_angle(angle)*radius
		var b:=a-Vector2.from_angle(angle-.9)*radius*.55-heading*radius*.52
		s.draw_line(a,b,bright,1.6,true)
	s.draw_circle(tip,radius*.87,hue,true,-1,true)
	s.draw_circle(tip,radius*.63,bright,true,-1,true)
	s.draw_circle(tip+heading*1.2,radius*.43,Color.WHITE,true,-1,true)

func stone(v):
	var s=v.surface
	for i in range(8,0,-1):
		var f:=i*.125
		var at:=u-f*.36
		if at<0.: continue
		var ash:=point(at)+Vector2(3.*sin(i*2.2+spin),-f*7.)
		glow(s,v.gait.shade,ash,Vector2.ONE*(10.+7.*f),Color("453129"),(1.-f)*.54)
		var ember:=ash+Vector2(2.,sin(i*7.3+spin)*8.)
		s.draw_line(ember,ember-heading*3.,Color(hue,1.-f),1.4,true)
	ribbon(s,8.,60.,hue,.72,3.,spin)
	ribbon(s,3.,39.,bright,.9)
	glow(s,v.gait.shade,tip,Vector2(19,19),hue,.6)
	# Rotate the facet normals against a fixed light instead of rotating
	# the highlight along with the stone.
	var outline:=PackedVector2Array()
	for j in 8: outline.append(tip+Vector2.from_angle(spin+j*PI*.25)*(9.+sin(j*4.23)))
	var core:=tip+Vector2(-2.7,-3.4)
	for j in 8:
		var a:=outline[j]
		var b:=outline[(j+1)%8]
		var normal:=((a+b)*.5-tip).normalized()
		var value:=clampf(.34+normal.dot(Vector2(-.56,-.8))*.56,0.,1.)
		var tone:=Color("302330" if clan else "282835").lerp(Color("bd9f82"),value)
		s.draw_colored_polygon([a,b,core],tone)
		s.draw_line(a,b,Color("271e1a"),1.3,true)
		if j%3==0:
			var crack:=a.lerp(core,.54)+normal.orthogonal()*1.26
			s.draw_polyline(PackedVector2Array([a,crack,crack.lerp(core,.69)]),hue,1.15,true)
		if value>.53: s.draw_line(a.lerp(core,.14),b.lerp(core,.14),Color("f5dba7"),1.22,true)
