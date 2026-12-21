extends RefCounted
## Source rectangles and contact anchors use the original atlas
## coordinates. Each frame has its own foot pivot so the plume never sets depth.
const TROOP=preload("res://art/royal_guard.png")
const SOIL=preload("res://art/ground_detail.webp")
const TOWN=preload("res://art/royal_village.png")
const X=[0,324,648,971,1295,1619]
const Y=[0,324,647,971]
const FEET=[[Vector2(174,300),Vector2(512,302),Vector2(806,307),Vector2(1117,301),Vector2(1431,297)],
	[Vector2(175,630),Vector2(509,624),Vector2(820,620),Vector2(1125,626),Vector2(1435,626)],
	[Vector2(159,941),Vector2(477,932),Vector2(782,945),Vector2(1092,946),Vector2(1413,945)]]
const BUILDINGS=[Rect2(15,1,478,507),Rect2(1043,13,482,492),Rect2(514,1,501,505)]
const SCAFFOLD=Rect2(1027,515,500,501)
const OAK=Rect2(1,519,508,493)
const PINE=Rect2(565,513,405,504)

static func soldier(v,p,at:Vector2,tint:Color):
	var dir:=posmod(roundi(Vector2(p.facing).angle()*4/PI),8)
	var col:int=[2,1,0,1,2,3,4,3][dir]
	var mirror:=dir in [3,4,5]
	var t:float=v.g.tick+v.elapsed/.2
	var step:bool=p.at!=p.prev
	var attack:float=t-p.last_strike
	var row:=0
	if attack<2.1:
		row=2 if attack>.38 else 0
		at+=Vector2(p.facing).normalized()*sin(attack/2.1*PI)*4.
	elif step:
		row=int(int(t*2)%2==0)
		at.y-=absf(sin(t*PI))*2.3
	else:
		at.y-=.85*sin(t*.84+p.id*1.3)
	var src:=Rect2(X[col],Y[row],X[col+1]-X[col],Y[row+1]-Y[row])
	var pivot:Vector2=FEET[row][col]-src.position
	if mirror: pivot.x=src.size.x-pivot.x
	var dest:=Rect2(at-pivot*.258,src.size*.258)
	if mirror: dest.size.x*=-1
	if v.gait.active(v): v.gait.draw(v,p,TROOP,dest,src,tint,14,row,col)
	else: v.surface.draw_texture_rect_region(TROOP,dest,src,tint)

static func bust(v,r:Rect2):
	v.surface.draw_texture_rect_region(TROOP,r,Rect2(393,16,201,193))

static func building(v,k:int,r:Rect2,tint:Color):
	v.surface.draw_texture_rect_region(TOWN,r,BUILDINGS[k],tint)

static func construction(v,p,r:Rect2,tint:Color):
	var scale:=.72+.24*smoothstep(.1,.73,p.progress)
	var dim:=r.size*scale
	var frame:=Rect2(Vector2(r.get_center().x-dim.x*.5,r.end.y-dim.y),dim)
	v.surface.draw_texture_rect_region(TOWN,frame,SCAFFOLD,tint)
	if p.progress>.55:
		# Raise the permanent walls from the bottom, leaving the crane visible.
		var fraction:=smoothstep(.55,1.,p.progress)
		var src:Rect2=BUILDINGS[p.kind]
		var off:=1.-fraction
		src.position.y+=src.size.y*off
		src.size.y*=fraction
		r.position.y+=r.size.y*off
		r.size.y*=fraction
		v.surface.draw_texture_rect_region(TOWN,r,src,tint)

static func tree(v,variant:int,r:Rect2,tint:Color,standing=null):
	var pine:=variant in [1,3,4]
	var src:=PINE if pine else OAK
	var base:=r.position+r.size*Vector2(.5,1)
	var dim:=Vector2(r.size.y*src.size.x/src.size.y,r.size.y)
	if r.size.x<60: dim=r.size
	var rect:=Rect2(base-Vector2(dim.x*.5,dim.y),dim)
	var shift:Color=[Color("bfd6ae"),Color("adcaad"),Color("a9c4ad"),Color("8db0ba"),Color("d0daae")][variant%5]
	if standing and v.enhanced and not v.atlas and v.zoom>.49:
		v.nature.canopy(v,standing,rect,src,tint*shift)
		return
	if variant in [2,4]: rect.size.x*=-1
	v.surface.draw_texture_rect_region(TOWN,rect,src,tint*shift)

static func ground(v,p,pt:Vector2,dim:Vector2):
	# The light is above and to the left. Ground, stones and leaf litter are
	# rendered under the sprite, independently of selection and collision.
	if p.kind>=v.WORKER:
		var unit_scale:=.74 if p.kind==v.WORKER else 1.
		for i in 5:
			v.ellipse(pt+Vector2(5,-3),Vector2(28,10)*unit_scale*(1.-.135*i),Color(.07,.09,.04,.12+.014*i))
		return
	var tree:bool=p.kind==v.TREE
	var spread:=Vector2(dim.x*.46,dim.y*(.105 if tree else .14))
	var base:=pt-Vector2(0,spread.y*.81)
	if tree:
		for i in 5:
			v.ellipse(base+Vector2(14,1),spread*(1.36-i*.21),Color(.03,.10,.015,.105))
	else:
		# Sample the dirt and flagstone parts of the game's landscape texture.
		for ring in 3:
			var pts:=PackedVector2Array()
			var uv:=PackedVector2Array()
			var colors:=PackedColorArray()
			for i in 44:
				var radius:=1.17-ring*.067+.052*sin(2.19*i+p.id)+.043*sin(4.71*i+p.at.x)
				var off:=Vector2.from_angle(i*TAU/44)*radius
				pts.append(base+off*spread)
				uv.append((Vector2(467,505)+off*Vector2(113,32))/SOIL.get_size())
				colors.append(Color(.95,.93,.87,[.33,.57,.86][ring]))
			v.surface.draw_polygon(pts,colors,uv,SOIL)
		for i in 4:
			v.ellipse(base+Vector2(9,-5),spread*(1.-i*.09),Color(.14,.1,.02,.13))
	if v.atlas: return
	for i in (9 if tree else 20):
		var phi:float=i*2.4+p.id
		var at:=base+Vector2.from_angle(phi)*spread*(1.06+.24*sin(i*5.3+p.at.x))
		var tone:=Color("96ab46b8") if i%2 else Color("657d2cac")
		if not tree and i%3:
			var size:=1.25+float(i%4)*.42
			v.surface.draw_circle(at,size,Color("443521"))
			v.surface.draw_circle(at-Vector2(.3,1),size*.86,Color("897558") if i%2 else Color("7f8068"))
			v.surface.draw_line(at-Vector2(size*.45,size*.73),at+Vector2(.5,-size*.89),Color("cebd8e"),1.1,true)
		else:
			for side in [-1,0,1]:
				var tip:=at+Vector2(3*side,-4-2*sin(phi)+abs(side))
				v.surface.draw_line(at,tip,tone,1.55,true)
