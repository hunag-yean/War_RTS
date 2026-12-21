extends Node2D
## All positions are in world space, below fog, placement guides and the HUD.
const Sim=preload("res://settlement.gd")
const CELL:=Vector2(32,24)
const BURSTS:=12
const Projectile=preload("res://projectile_art.gd")
const Impact=preload("res://impact_art.gd")
const MAX_CONTACTS:=96
var sparks:Array[GPUParticles2D]=[]
var lights:Array[PointLight2D]=[]
var emitted:=0
var heat:Array=[]
var clock:=0.0
var glow:GradientTexture2D

func _ready() -> void:
	light_mask=0
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.18,.47,1])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.83),Color(1,1,1,.26),Color.TRANSPARENT])
	glow=GradientTexture2D.new()
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1,.5)
	glow.width=128
	glow.height=128
	glow.gradient=ramp
	for i in 7:
		var light:=PointLight2D.new()
		light.texture=glow
		light.color=Color("ffbb61")
		light.range_item_cull_mask=1
		light.enabled=false
		add_child(light)
		lights.append(light)
	var mat:=ParticleProcessMaterial.new()
	mat.particle_flag_disable_z=true
	mat.direction=Vector3(0,-1,0)
	mat.spread=84
	mat.initial_velocity_min=56
	mat.initial_velocity_max=156
	mat.gravity=Vector3(0,370,0)
	mat.scale_min=1.55
	mat.scale_max=3.35
	var fade:=Gradient.new()
	fade.offsets=PackedFloat32Array([0,.34,1])
	fade.colors=PackedColorArray([Color("fffbe5"),Color("ffc251"),Color("e8520900")])
	var palette:=GradientTexture1D.new()
	palette.gradient=fade
	mat.color_ramp=palette
	var additive:=CanvasItemMaterial.new()
	additive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	for i in BURSTS:
		var puff:=GPUParticles2D.new()
		puff.emitting=false
		puff.one_shot=true
		puff.amount=13
		puff.lifetime=.34
		puff.explosiveness=.96
		puff.local_coords=true
		puff.process_material=mat
		puff.material=additive
		puff.light_mask=0
		puff.visibility_rect=Rect2(-92,-96,184,192)
		add_child(puff)
		sparks.append(puff)

func clear() -> void:
	heat.clear()
	for puff in sparks:
		puff.emitting=false
		puff.hide()
	for light in lights: light.enabled=false
	queue_redraw()

func impact(e:Dictionary,view:Rect2,age:float,clan:=false) -> void:
	var ranged:=e.has("contact")
	var cell:Vector2i=e.get("contact",e.pos)
	var height:=Projectile.height(e.kind,e.airborne,e.connected) if ranged else 30.
	var pt:Vector2=(Vector2(cell)+Vector2(.5,.5))*CELL-Vector2(0,height)
	var span:=Impact.lifetime(e.weapon,e.connected) if ranged else .36
	if not view.grow(80.).has_point(pt) or age>=span: return
	var weapon:int=e.get("weapon",0)
	var color:=Projectile.palette(weapon,e.red!=clan) if ranged else Color("ffbb61")
	if not ranged:
		var puff:=sparks[emitted%BURSTS]
		puff.position=pt
		puff.show()
		puff.restart()
		puff.emitting=true
	emitted+=1
	if heat.size()>=MAX_CONTACTS: heat.pop_front()
	heat.append({"at":pt,"age":age,"birth":clock-age,"span":span,"weapon":weapon,
		"building":e.get("kind",Sim.GUARD)<=Sim.BARRACKS,"heading":(Vector2(e.facing)*CELL).angle(),
		"red":e.red,"ranged":ranged,"color":color,"cell":cell,"airborne":e.get("airborne",false),
		"connected":e.get("connected",true),"seed_id":fposmod(cell.x*.34+cell.y*.27+clock-age,TAU)})

func illuminate(i:int,where:Vector2,energy:float,radius:float,color:=Color("ffbb61")) -> void:
	var light:=lights[i]
	light.position=where
	light.color=color
	light.energy=energy*.52
	light.texture_scale=radius/64.0
	light.enabled=true

func update(g:Sim,_dt:float,now:float,view:Rect2,speed:float) -> void:
	clock=now
	for puff in sparks: puff.speed_scale=speed
	for light in lights: light.enabled=false
	var i:=0
	for p:Sim.Piece in g.things.values():
		if p.kind>Sim.MINE or p.progress<1 or not g.seen(p): continue
		var pos:=Vector2(p.area.position.x+p.area.size.x*.5,p.area.end.y)*CELL
		pos+=Vector2(0,-34 if p.kind==Sim.MINE else -56)
		if not view.grow(50).has_point(pos): continue
		var flicker:=.054*sin(now*7+p.id)+.025*cos(now*19+p.id)
		illuminate(i,pos,(.65 if p.kind==Sim.MINE else .34)+flicker,47 if p.kind==Sim.MINE else 94)
		i+=1
		if i==4: break
	for j in range(heat.size()-1,-1,-1):
		var flame:Dictionary=heat[j]
		flame.age=maxf(0.,clock-flame.birth)
		if flame.age>=flame.span or not g.sight.visible(flame.cell):
			heat.remove_at(j)
			continue
		if i<lights.size() and flame.age<.22 and flame.connected:
			var strength:=1. if flame.weapon in [4,6] else (.52 if flame.ranged else .78)
			illuminate(i,flame.at,strength*(1.0-flame.age/.22),110.*strength,flame.color)
			i+=1
	queue_redraw()

const Ink=preload("res://battle_ink.gd")

func _draw() -> void:
	var slashes:={}
	for hit in heat:
		if hit.ranged:
			Impact.paint(self,hit)
			continue
		var t:float=hit.age/.36
		var center:Vector2=hit.at
		var angle:float=hit.heading
		var shade:=Color("ffbc73") if hit.red else Color("d7f6ff")
		var axis:=Vector2.from_angle(angle)
		if hit.building or hit.weapon==10:
			var heavy:bool=hit.building or hit.weapon in [4,10]
			var color:=Color("edb870") if hit.building else (Color("b9b1a5") if heavy else shade)
			for i in (12 if heavy else 5):
				var vel:=axis.rotated(sin(i*15.3)*(2.8 if heavy else 1.2))*(19+fmod(i*8.67,24))
				var tip:=center+vel*t+Vector2(0,50*t*t-29*t)
				draw_line(tip,tip-vel*.17,Color(color,1.-t),3.2 if heavy else 1.6,true)
			if heavy: draw_circle(center,8+t*27,Color(color,.25*(1-t)))
			continue
		var pivot:=center-axis*26
		# A tapering sword trail sweeps past the contact point.
		var key:=[t,shade]
		if not slashes.has(key):
			var slash:=Ink.new()
			for j in 10:
				var alpha:float=(j+1)*.083*pow(1-t,2)
				slash.arc(Vector2(28,28),4,Color(shade,alpha),1+j*.25,j*.135,.15)
			slashes[key]=slash
		slashes[key].draw(self,pivot,angle-1.13+t*1.8)
		if t<.45:
			draw_circle(center,3.4*(1-t),Color(1,.94,.68,1-t/.45))
			draw_arc(center,6+t*22,0,TAU,26,Color(shade,.6-t),1.3,true)
