extends RefCounted
## Projectile cues only. Attacks use the original painted frames and joint motion.
## Keep the launch direction even if the attacker turns before the shot is drawn.
var launches:={}

func reset():
	launches.clear()

func sample(g):
	for key in launches.keys():
		if g.tick-key.z>6: launches.erase(key)

func strike(p,tick:int):
	if p.variant in [1,4,5,6,8,11]:
		launches[Vector4i(p.at.x,p.at.y,tick,p.variant)]=p.facing

func flight(v,shot:Array)->Vector3:
	var cell:Vector2i=shot[0]
	var role:int=shot[7]
	var dir:Vector2i=launches.get(Vector4i(cell.x,cell.y,shot[2],role),Vector2i.ZERO)
	if dir==Vector2i.ZERO: return Vector3.ZERO
	var d:=Vector2(dir).normalized()
	# Align with the bow, staff and cart cues in weapons.gd and mounts.gd.
	# Z is the visual delay in ticks, independent of the damage calculation.
	match role:
		1,8: return Vector3(d.x*24.,d.y*24.-36.,.85)
		5,6: return Vector3(d.x*12.,d.y*12.-53.,.78)
		4: return Vector3(d.x*25.,d.y*25.-47.,.57)
		v.Sim.Corps.AIR: return Vector3(d.x*31.,d.y*31.-70.,.15)
	return Vector3.ZERO
