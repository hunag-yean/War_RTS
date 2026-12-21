extends RefCounted
## All animation is sampled in world space from simulation time. No per-frame
## random numbers and no changes to the harvest, navigation or visibility grids.
const Sites=preload("res://site_art.gd")
const Royal=preload("res://royal_art.gd")
const STEP=preload("res://settlement.gd").STEP
const COLS:=5
const ROWS:=7
const LAMPS:=[Vector2(.306,.53),Vector2(.636,.614),Vector2(.455,.52)]
const SEAMS:=[Vector2(.46,.183),Vector2(.586,.105),Vector2(.611,.273),Vector2(.764,.414),Vector2(.732,.508)]
var links:=PackedInt32Array()
var tree_uv:=[]
var joints:=PackedVector2Array()
var strikes:={}
var patches:={}
var tick:=-1

func _init():
	for row in ROWS+1:
		for col in COLS+1:
			joints.append(Vector2(float(col)/COLS,float(row)/ROWS))
			if col==COLS or row==ROWS: continue
			var n:=row*(COLS+1)+col
			links.append_array(PackedInt32Array([n,n+1,n+COLS+1,n+COLS+1,n+1,n+COLS+2]))
	for kind in 5:
		var region:Rect2=Royal.PINE if kind in [1,3,4] else Royal.OAK
		var uv:=PackedVector2Array()
		for u in joints:
			if kind in [2,4]: u.x=1.-u.x
			uv.append((region.position+u*region.size)/Royal.TOWN.get_size())
		tree_uv.append(uv)

func reset():
	strikes.clear()
	tick=-1

func sample(g):
	if tick==g.tick: return
	if tick+1!=g.tick: reset()
	tick=g.tick
	for key in strikes.keys():
		var node=g.things.get(key)
		if not node or not g.seen(node) or tick-strikes[key].x>=4: strikes.erase(key)
	for worker in g.forces.values():
		# WorkMotion.phase reaches 0.50 on the first frame of work 3, 7 and 11.
		if worker.kind!=g.WORKER or worker.task!="gather" or worker.work%4!=3: continue
		var node=g.things.get(worker.resource)
		if not node or not g.seen(worker) or not g.seen(node): continue
		var side:=signi(node.area.get_center().x-worker.at.x)
		if not side: side=1 if worker.id%2 else -1
		strikes[node.id]=Vector2i(tick,side)

func contact(v,p)->Vector2:
	if not strikes.has(p.id) or v.g.things.get(p.id)!=p or not v.g.seen(p): return Vector2(-1,0)
	var hit:Vector2i=strikes[p.id]
	return Vector2((v.g.tick-hit.x)*STEP+v.elapsed,hit.y)

# Keep in step with surface.gdshader. A gust travels across the meadow instead
# of starting a new wind cycle at every clump or when the camera moves.
static func wind(pt:Vector2,t:float)->float:
	return .72*sin(pt.dot(Vector2(.014,.006))-t*1.83+.51*sin(pt.y*.023+t*.72))+.28*sin(pt.dot(Vector2(.031,-.019))-t*2.76)

static func recoil(age:float)->float:
	if age<0. or age>=.8: return 0.
	return 8.4*sin(17.5*age)*exp(-5.2*age)*(1.-smoothstep(.52,.8,age))

static func branch(uv:Vector2,height:float,gust:float,t:float,pine:bool,shake:float)->Vector2:
	var rise:=1.-uv.y
	var crown:=smoothstep(.21,.91,rise)
	var flank:=2.*uv.x-1.
	var spring:=sin(t*3.5+rise*10.+flank*1.4)
	var reach:=absf(flank)*crown
	var lean:=(gust*(.043 if pine else .032)+.006*spring)*height
	var tip:=crown*(rise*.72+.28)*(lean+shake)
	var ripple:=cos(t*4.7+flank*5.6+uv.y*9.)*reach
	return Vector2(tip+ripple*1.32,reach*(spring*1.54+flank*gust*2.)+absf(tip)*.092)

func canopy(v,p,r:Rect2,src:Rect2,color:Color):
	var s=v.surface
	var at:=r.position+r.size*Vector2(.5,1.)
	var t:float=v.g.tick*STEP+v.elapsed
	var gust:=wind(at,t)
	var local:=t+at.x*.018+at.y*.009
	var hit:=contact(v,p)
	var kick:=recoil(hit.x)*hit.y
	var pine:=src==Royal.PINE
	var blend:float=smoothstep(.49,.85,v.zoom)
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	for u in joints:
		var delta:=branch(u,r.size.y,gust,local,pine,kick)
		points.append(r.position+u*r.size+delta*blend)
		var sheen:=1.+blend*smoothstep(.23,.9,1.-u.y)*(.065*gust+.032*sin(local*2.+u.x*6.+u.y*3.))
		colors.append(color*Color(sheen,sheen,1.+.4*(sheen-1.)))
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),links,points,colors,tree_uv[p.variant],PackedInt32Array(),PackedFloat32Array(),Royal.TOWN.get_rid())
	if v.zoom<.63: return
	if p.id%3==0:
		var phase:=fposmod(t+p.id*.377,7.7)/4.1
		if phase<1.: leaf(s,r,phase,local,p.id,v.g.rules.biome)
	if hit.x>=0.:
		for j in 3:
			var age:=hit.x*1.32-j*.078
			if age>0. and age<1.: leaf(s,r,age,local,p.id+j+4,v.g.rules.biome)

static func leaf(s,r:Rect2,age:float,t:float,key:int,biome:int):
	var phase:=key*4.21+age*10.
	var at:=r.position+r.size*Vector2(.47+.19*sin(key)+age*.21,.34+.58*age)
	at+=Vector2(8.*sin(phase)+4.*sin(t*2.),3.*cos(phase*2.))
	var tint:=Color("bed64b")
	if biome==2: tint=Color("eea23a")
	if biome==3: tint=Color("d8eeff")
	var axis:=Vector2.from_angle(phase*.83)*2.8
	s.draw_line(at-axis,at+axis,Color(tint,sin(age*PI)*.88),1.6+absf(cos(phase)),true)

# Anchor roots, flex the middle joints, then let the tips and flowers follow.
static func tuft(v,at:Vector2,key:int,t:float,flowers:bool,reed:=false):
	var wind_here:=wind(at,t)
	var strength:=wind_here*(5.4 if reed else 4.7)
	var blades:=PackedVector2Array()
	var shades:=PackedColorArray()
	var indices:=PackedInt32Array()
	var light:=Color("afc84a") if not reed else Color("adbc59")
	var dark:=Color("355b1f") if not reed else Color("476b2e")
	if v.g.rules.biome==2: light=Color("d9ae44")
	if v.g.rules.biome==3: light=Color("b3cebd")
	var s=v.surface
	for i in (9 if reed else 15):
		var angle:=key*1.37+i*2.73
		var foot:=at+Vector2(cos(angle*3.2)*(11. if reed else 22.),3.*sin(angle*.7))
		var length:=(17. if reed else 11.5)+4.6*cos(angle*2.)
		var sway:=strength+1.38*sin(3.8*t+angle)
		var bent:=cos(angle)*6.
		var elbow:=foot+Vector2(.35*bent+.28*sway,-.6*length)
		var tip:=foot+Vector2(bent+sway,-length+.065*absf(sway*bent))
		var dx:=Vector2(1.15,0)
		var n:=blades.size()
		blades.append_array(PackedVector2Array([foot-dx,foot+dx,elbow-dx*.7,elbow+dx*.7,tip]))
		indices.append_array(PackedInt32Array([n,n+1,n+2,n+1,n+3,n+2,n+2,n+3,n+4]))
		var mid:=dark.lerp(light,.44+.21*sin(angle))
		shades.append_array(PackedColorArray([dark,dark,mid,mid,light]))
		if reed and i%3==0:
			s.draw_line(tip,tip+(tip-elbow)*.72,Color("bf8940"),2.8,true)
		elif flowers and i%3==0:
			s.draw_circle(tip,1.85,Color("ffcb68") if i%2 else Color("fff3cd"),true,-1,true)
	RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),indices,blades,shades)

static func mist(v,pos:Vector2,radius:Vector2,c:Color):
	v.surface.draw_texture_rect(v.gait.shade,Rect2(pos-radius,radius*2.),false,c)

func mine(v,p,b:Rect2):
	if v.g.things.get(p.id)!=p or not v.g.seen(p): return
	var s=v.surface
	var t:float=v.g.tick*STEP+v.elapsed
	var beat:=contact(v,p)
	var local:float=t+p.at.x*.61+p.at.y*.29
	var pulse:=0. if beat.x<0. else sin(clampf(beat.x*2.4,0.,1.)*PI)
	for i in LAMPS.size():
		var lamp:Vector2=b.position+b.size*LAMPS[i]
		var phase:=local+i*2.7
		var light:=.65+.14*sin(6.*phase)+.075*sin(11.3*phase+.3)+pulse*.13
		var glow:=Vector2(16,20)*light*(.78 if i==2 else 1.)
		mist(v,lamp,glow*1.75,Color(1.,.43,.05,.5*light))
		mist(v,lamp,glow*.48,Color(1.,.87,.37,.8*light))
		s.draw_circle(lamp,1.7*light,Color("fff6b4"),true,-1,true)
	# A soft highlight passes between seams. Avoid flashing the whole rock.
	for i in SEAMS.size():
		var u:=fposmod(local-i*.37,5.9)
		if u>=1.48: continue
		var power:=pow(sin(PI*u/1.48),3.)
		var ore:Vector2=b.position+b.size*SEAMS[i]+Vector2(4,-3)*(u-.74)
		mist(v,ore,Vector2(11,7),Color(1.,.71,.17,.61*power))
		for axis in [Vector2(5,-1.3),Vector2(.56,3.4)]:
			s.draw_line(ore-axis*power,ore+axis*power,Color(1.,.98,.7,power*.88),1.2,true)
	if beat.x<0.: return
	var mouth:=b.position+b.size*Vector2(.505,.565)
	var cart:=b.position+b.size*Vector2(.454,.658)
	for j in 6:
		var u:=clampf((beat.x-j*.036)*1.62,0.,1.)
		if u<=0. or u>=1.: continue
		var pos:=mouth+Vector2((j-3)*4.-7.*u,-u*15.)
		mist(v,pos,Vector2(9,7)*(.44+u),Color(.84,.67,.41,.43*sin(u*PI)))
		var a:=minf(1.,u*1.66)
		if a>=1.: continue
		var chip:=mouth.lerp(cart,a)+Vector2(10.*sin(8.*j+p.id)*a,-36.*a*(1.-a))
		s.draw_circle(chip,2.15,Color("87501e"),true,-1,true)
		s.draw_circle(chip-Vector2(.3,.6),1.48,Color("ffe681" if j%2 else "e6a335"),true,-1,true)

static func exhausted(v,base:Vector2,age:float):
	# Keep the debris beneath units. The cells are already open for movement.
	var b:=Rect2(base-Vector2(86,148),Vector2(172,148))
	var key:=int(base.x+base.y)
	var fade:=1.-smoothstep(1.56,2.78,age)
	mist(v,base-Vector2(0,24),Vector2(106,49),Color(.18,.11,.05,.83*fade))
	for i in 6:
		var debris:=base+Vector2(sin(key+3.8*i)*44.,-21.-19.*cos(i*2.8))
		var size:=Vector2(60,37)*(.79+.21*cos(key+i))
		if i%2: size.x*=-1.
		var color:=Color(.89,.78,.63,fade*smoothstep(.18,.68,age))
		v.surface.draw_texture_rect_region(v.DETAILS,Rect2(debris-size.abs()*.5,size),Rect2(634,640,292,270),color)
	if age<1.22:
		var rock:=Sites.Layer.new(v.HOUSES,v.HREG[v.MINE],b)
		Sites.FX.collapse(v,rock,1.,age,key,Color(.95,.96,1.))
	Sites.FX.dust(v,b,age,.94,key,false)
	for i in 9:
		var u:=clampf((age-.06*i)/1.55,0.,1.)
		if u<=0. or u>=1.: continue
		var off:=Vector2(sin(i*5.)*(43.+44.*u),-27.-u*(36.+24.*cos(i*7.)))
		mist(v,base+off,Vector2(37,31)*(.43+u),Color(.63,.54,.42,.53*sin(PI*u)))

# Sparse grass in 8x8 cell buckets. The static mesh and seed are local to
# the renderer. Visiting a bucket in a different order never changes a map.
class Grass:
	var cell:Vector2i
	var center:Vector2
	var blades:=PackedVector2Array()
	var hues:=PackedColorArray()
	var triangles:=PackedInt32Array()
	var phase:float
	func _init(pos:Vector2i,rng:RandomNumberGenerator,biome:int):
		cell=pos
		center=(Vector2(pos)+Vector2(.5,.5))*Vector2(32,24)
		phase=rng.randf()*TAU
		var height:=rng.randf_range(5.5,10.5)
		var light:Color=[Color("9eb94b"),Color("86a658"),Color("daab55"),Color("afc6ad"),Color("c8bb56")][biome]
		var shade:=Color("294914")
		for i in rng.randi_range(7,14):
			var root:=center+Vector2(rng.randf_range(-12,12),rng.randf_range(-3,3))
			var end:=root+Vector2(rng.randf_range(-5,5),-height*rng.randf_range(.56,1.2))
			var edge:=Vector2(1.25,0)
			blades.append_array(PackedVector2Array([root-edge,root+edge,end]))
			hues.append_array(PackedColorArray([Color(shade,.34),Color(shade,.42),Color(light,rng.randf_range(.64,.96))]))
			triangles.append_array(PackedInt32Array([3*i,3*i+1,3*i+2]))

	func paint(s,t:float,landscape_wind:float):
		var bend:=landscape_wind*3.8
		var flutter:=sin(t*3.2+phase)*1.32
		var moved:=blades.duplicate()
		for i in range(2,moved.size(),3):
			moved[i]+=Vector2(bend+flutter*(.4+.03*i),absf(bend)*.17)
		RenderingServer.canvas_item_add_triangle_array(s.get_canvas_item(),triangles,moved,hues)

func seed_meadow(land,tiles):
	patches.clear()
	var rng:=RandomNumberGenerator.new()
	rng.seed=land.number*97+1231
	for y in range(1,land.side-1):
		for x in range(1,land.side-1):
			if rng.randf()>.12 or land.terrain[y][x] or tiles.coast.get_pixel(x,y).a<.99: continue
			var cell:=Vector2i(x,y)
			var bucket:=cell/8
			if not patches.has(bucket): patches[bucket]=[]
			patches[bucket].append(Grass.new(cell,rng,land.biome))

func meadow(v,view:Rect2,t:float):
	var size:=Vector2(256,192)
	var start:=Vector2i((view.position/size).floor())
	var end:=Vector2i((view.end/size).ceil())
	for y in range(start.y,end.y):
		for x in range(start.x,end.x):
			for patch:Grass in patches.get(Vector2i(x,y),[]):
				if not view.has_point(patch.center) or v.tiles.coast.get_pixelv(patch.cell).b>.5: continue
				patch.paint(v.surface,t,wind(patch.center,t))
