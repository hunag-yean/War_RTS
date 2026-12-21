extends SceneTree
const Walk=preload("res://march.gd")
const R=preload("res://regiment.gd")
const Royal=preload("res://royal_art.gd")
const Mounts=preload("res://mounts.gd")

func check_mesh(points:PackedVector2Array,uv:PackedVector2Array,indices:PackedInt32Array):
	assert(uv.size()==points.size() and indices.size()>0 and indices.size()%3==0)
	for p in points: assert(p.is_finite())
	for u in uv: assert(u.x>=0. and u.y>=0. and u.x<=1. and u.y<=1.)
	for i in indices: assert(i>=0 and i<points.size())

func _initialize():
	var total:=0
	var count:=0
	for army in 2:
		for role in Walk.SKIN[army].size():
			var skin:String=Walk.SKIN[army][role]
			if not skin: continue
			for col in 5:
				var src:=R.region(army,role,col)
				var tex:=R.sheet(R.SETS[army][role])
				if skin=="guard":
					src=Rect2(Royal.X[col],0,Royal.X[col+1]-Royal.X[col],324)
					tex=Royal.TROOP
				var rig:=Walk.Rig.new(skin,col,Walk.outline(skin,col,src.size),src,tex.get_size())
				var dir:=Vector2.DOWN.rotated(-PI*.25*col)
				var a:=rig.pose(0.,dir,1.,false,0.)
				var b:=rig.pose(PI,dir,1.,false,0.)
				var wrap:=rig.pose(TAU,dir,1.,false,0.)
				var reverse:=rig.pose(0.,Vector2(-dir.x,dir.y),-1.,false,0.)
				check_mesh(a,rig.uvs,rig.indices)
				var swing:=0.
				for i in a.size():
					assert(a[i].distance_to(wrap[i])<.001)
					assert(b[i].distance_to(reverse[i])<.001)
					swing=maxf(swing,a[i].distance_to(b[i]))
				assert(swing>1.,skin+str(col))
				if skin=="guard" and col==2:
					# The wrist has a much larger excursion than the helmet.
					var wrist:Vector2=rig.arm(Walk.Rig.NEAR_ARM,0.,1.,0.,1.)[1]*Vector2(44,64)
					var other:Vector2=rig.arm(Walk.Rig.NEAR_ARM,PI,1.,0.,1.)[1]*Vector2(44,64)
					assert(other.x+10.<wrist.x)
				if role==11: assert(rig.pose(.4,dir,1.,true,0.)!=rig.pose(.4,dir,1.,false,0.))
				total+=a.size()
				count+=1
	assert(count==80)
	for kind in 4:
		for col in 5:
			var saddle:=Mounts.Saddle.new(Mounts.HEM[kind][col],Rect2(0,0,1,1),Vector2.ONE)
			var a:=saddle.pose(0.,Vector2.RIGHT,kind==3)
			check_mesh(a,saddle.uvs,saddle.indices)
			assert(a!=saddle.pose(PI*.25,Vector2.RIGHT,kind==3))
	print(count," upper body meshes, ",total," vertices, stride continuity, mirror, grip, load and 20 saddle poses PASS")
	quit()
