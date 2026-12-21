extends RefCounted
## Building presentation. All lengths are in world pixels and times in game seconds.
const F=preload("res://frontier_art.gd")
const R=preload("res://regiment.gd")
const Royal=preload("res://royal_art.gd")
const A=preload("res://action_art.gd")
const FX=preload("res://site_fx.gd")
const Sim=preload("res://settlement.gd")
const HALL=Sim.HALL
const FARM=Sim.FARM
const BARRACKS=Sim.BARRACKS
const PORT=Sim.Industry.PORT
const BREACH=.44

var last:={}
var current:={}
var ending:=0.

func reset():
	last.clear()
	current.clear()
	ending=0.

func finish(dt:float):
	# A lethal hit on the last keep stops simulation time immediately.
	ending=minf(3.,ending+dt)

static func bounds(kind:int,red:bool,pt:Vector2)->Rect2:
	var size:=Vector2(273,260) if red else Vector2(280,254)
	if kind==FARM: size=Vector2(148,132)
	elif kind==BARRACKS: size=Vector2(211,188)
	return Rect2(pt-Vector2(size.x*.5,size.y),size)

static func condition(progress:float,hp:int,total:int)->Vector2:
	# The first 10% is the foundation. Construction grants the rest in
	# rounded increments. Never mistake unfinished masonry for battle damage.
	var expected:=mini(total,ceili(total*.1)+ceili(total*.9*progress))
	return Vector2(progress,clampf(1.-float(hp)/maxi(1,expected),0.,1.))

func sample(g):
	last=current
	current={}
	for p in g.forces.values():
		if p.kind<=BARRACKS and g.seen(p):
			current[p.id]=condition(p.progress,p.hp,p.total)

func state(p,alpha:float,live:bool)->Vector2:
	var now:=condition(p.progress,p.hp,p.total)
	if live and current.get(p.id)==now and last.has(p.id):
		return (last[p.id] as Vector2).lerp(now,clampf(alpha,0.,1.))
	return now

# Only cross-fade during the step that actually crosses the threshold.
# A building left at exactly 56% HP must not show two superimposed roofs.
func breach(p,alpha:float,live:bool)->float:
	var now:=condition(p.progress,p.hp,p.total)
	var target:=float(now.y>=BREACH)
	if not live or current.get(p.id)!=now or not last.has(p.id): return target
	var old:Vector2=last[p.id]
	return lerpf(float(old.y>=BREACH),target,smoothstep(.08,.82,alpha))

# One source of texture coordinates for the rising walls, scars and falling pieces.
class Layer:
	var tex:Texture2D
	var src:Rect2
	var box:Rect2
	func _init(texture:Texture2D,region:Rect2,rect:Rect2):
		tex=texture
		src=region
		box=rect

	func course(v,tint:Color,height:float,seconds:float,seed_id:int):
		if height<.001 or tint.a<.002: return
		if seconds<0.: paint(v.surface,tint,height)
		else: FX.collapse(v,self,height,seconds,seed_id,tint)

	func paint(s,tint:Color,height:=1.,ragged:=false):
		if height<=0. or tint.a<.002: return
		if height>=1.:
			s.draw_texture_rect_region(tex,box,src,tint)
			return
		# Stagger the courses along the front rather than wiping a flat line.
		var verts:=PackedVector2Array([Vector2(0,1)])
		var spread:=minf(1.,minf(height,1.-height)*6.)
		for i in 17:
			var x:=i/16.
			var step:=sin(i*7.7+box.position.x)*.044+sin(5.*x)*.037
			if ragged: step+=.095*sin(17.*x)+.24*(x-.45)
			verts.append(Vector2(x,clampf(1.-height+step*spread,.001,.998)))
		verts.append(Vector2.ONE)
		var uv:=PackedVector2Array()
		for j in verts.size():
			uv.append((src.position+src.size*verts[j])/tex.get_size())
			verts[j]=box.position+box.size*verts[j]
		s.draw_polygon(verts,[tint],uv,tex)

static func trade(team:int,row:int,stage:int,b:Rect2)->Layer:
	var src:Rect2=F.CUTS[team][row][stage]
	return Layer.new(F.SHEETS[team],src,F.fit(row,stage,bool(team),b,src))

static func town(team:int,tile:int,b:Rect2)->Layer:
	var src:=Rect2((tile%4)*313.5+1,(tile/4)*313.5+1,311.5,311.5)
	return Layer.new(R.TOWNS[team],src,b)

static func dock(b:Rect2)->Rect2:
	return Rect2(b.position+b.size*Vector2(.08,.29),b.size*Vector2(.84,.71))

static func vessel(team:int,b:Rect2)->Layer:
	var ship:Texture2D=preload("res://companies.gd").AIRSHIPS[team]
	return Layer.new(ship,Rect2(Vector2.ZERO,ship.get_size()),Rect2(b.position,b.size*Vector2(1,.61)))

# Stages 0,1,2,3,4 correspond to foundation, frame, completed, damaged, rubble.
static func layer(kind:int,id:int,team:int,b:Rect2,stage:int)->Layer:
	if kind==FARM and id:
		if id==PORT: return trade(team,1,stage,dock(b))
		if id in F.TRADES: return trade(team,F.TRADES.find(id),stage,b)
		if stage in [0,4]:
			var row:=1 if id in [6,7,8] else 2
			return trade(team,row,stage,b)
		return town(team,14 if id==15 else R.BLD[id],b)
	if stage==2 or (kind==HALL and id and stage==3):
		if kind==HALL and id: return town(team,3+id,b)
		if team: return town(team,[0,2,1][kind],b)
		return Layer.new(Royal.TOWN,Royal.BUILDINGS[kind],b)
	if kind==FARM and not team:
		var n:=stage+int(stage==4)
		return Layer.new(A.FARM,Rect2(512*(n%3)+4,512*(n/3)+4,504,494),b)
	var row:=4 if kind==FARM else team*2+int(kind==BARRACKS)
	return Layer.new(A.Motion.SHEETS[6],A.Motion.source(6,row,stage),b)

static func unique_roof(kind:int,id:int)->bool:
	return (kind==HALL and id>0) or (kind==FARM and id>0 and id!=PORT and id not in F.TRADES)

static func scar_height(damage:float)->float:
	return 1.-.37*smoothstep(.32,.94,damage)

static func construct(v,p,b:Rect2,team:int,amount:float,tint:Color,working:bool,seconds:=-1.):
	var seed_id:int=int(b.position.x)+p.kind
	var base:=layer(p.kind,p.variant,team,b,0)
	var frame:=layer(p.kind,p.variant,team,b,1)
	var roof:=layer(p.kind,p.variant,team,b,2)
	var custom:=unique_roof(p.kind,p.variant)
	var walls:=smoothstep(.08,.52,amount)
	var finish:=smoothstep(.43,.95,amount)
	base.course(v,Color(tint,1.-smoothstep(.23,.46,amount)),1.,seconds,seed_id)
	if not custom:
		frame.course(v,Color(tint,1.-smoothstep(.65,.86,amount)),walls,seconds,seed_id)
		roof.course(v,tint,finish,seconds,seed_id)
	else:
		roof.course(v,tint,walls*.43+finish*.57,seconds,seed_id)
	if p.kind==FARM and p.variant==PORT:
		vessel(team,b).course(v,tint,smoothstep(.66,.97,amount),seconds,seed_id+1)
	if seconds<.3: FX.scaffold(v,b,amount,working,team,tint,1.-smoothstep(0.,.3,seconds))

static func complete(v,p,b:Rect2,team:int,damage:float,tint:Color,live:bool,worn:float):
	var s=v.surface
	var id:int=p.variant
	var custom:=unique_roof(p.kind,id)
	if p.kind==FARM and id in F.TRADES and worn==0. and live:
		F.site(v,id,bool(team),2,b,tint)
	elif custom:
		layer(p.kind,id,team,b,2).paint(s,tint,scar_height(damage),true)
	else:
		if worn<1.:
			layer(p.kind,id,team,b,2).paint(s,Color(tint,1.-smoothstep(.64,1.,worn)))
		if worn>0.:
			layer(p.kind,id,team,b,3).paint(s,Color(tint,worn))
	if p.kind==FARM and id==PORT:
		vessel(team,b).paint(s,tint,scar_height(damage),true)
	if live and v.enhanced and damage<.38 and ((team and p.kind in [HALL,BARRACKS]) or (p.kind==FARM and id in [9,10])):
		v.Painted.life(v,b.position+b.size*Vector2(.5,.25),v.g.tick*v.Sim.STEP+v.elapsed,bool(team),p.kind)

func draw(v,p,b:Rect2,tint:Color):
	var team:=int(p.red!=v.g.rules.clan)
	var live:bool=v.g.forces.get(p.id)==p and v.g.seen(p)
	var pose:=state(p,v.elapsed/v.Sim.STEP,live)
	tint*=Color.WHITE.lerp(Color("90746b"),smoothstep(.04,1.,pose.y))
	if pose.x<1.:
		construct(v,p,b,team,pose.x,tint,live and v.fronts.builders.has(p.id))
	else:
		complete(v,p,b,team,pose.y,tint,live,breach(p,v.elapsed/v.Sim.STEP,live))
	if not live: return
	var time:float=v.g.tick*v.Sim.STEP+v.elapsed
	if pose.y>.14:
		FX.burn(v,b,p.kind,p.variant,team,pose,time)
	if p.flash>v.g.tick:
		FX.chips(v,b,pose.x,v.elapsed/v.Sim.STEP,p.id+v.g.tick)

func ruin(v,e,bottom:Vector2,t:float):
	var seconds:float=t*e.life*v.Sim.STEP+ending
	if seconds>=e.life*v.Sim.STEP or not v.FIELD.grow(390.*v.zoom).has_point(v.display_origin+bottom*v.zoom): return
	var b:=bounds(e.kind,e.red,bottom)
	var team:=int(e.red!=v.g.rules.clan)
	var pose:=condition(e.progress,e.hp,e.total)
	var loss:float=pose.y
	var rubble:=layer(e.kind,e.variant,team,b,4 if pose.x>.25 else 0)
	var fade:=1.-smoothstep(1.85,2.8,seconds)
	if pose.x<.25: fade*=.7
	rubble.paint(v.surface,Color(.82,.74,.68,fade*smoothstep(.14,.55,seconds)))
	if seconds<1.25:
		var tint:=Color.WHITE.lerp(Color("90746b"),smoothstep(.04,1.,loss))
		if pose.x<1.:
			construct(v,e,b,team,pose.x,tint,false,seconds)
		else:
			var stage:=3 if loss>=BREACH else 2
			var height:=scar_height(loss) if unique_roof(e.kind,e.variant) else 1.
			var material:=layer(e.kind,e.variant,team,b,stage)
			FX.collapse(v,material,height,seconds,e.site_id,tint)
			if e.kind==FARM and e.variant==PORT:
				FX.collapse(v,vessel(team,b),scar_height(loss),seconds,e.site_id+1,tint)
		if loss>.14 and not e.demolish:
			FX.burn(v,b,e.kind,e.variant,team,pose,e.age*v.Sim.STEP+seconds,seconds)
	FX.dust(v,b,seconds,pose.x,e.site_id,not e.demolish and loss>.4)
