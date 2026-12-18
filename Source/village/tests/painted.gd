extends SceneTree
const Art=preload("res://painted.gd")
func _initialize():
	for i in Art.SHEETS.size():
		var size=Art.SHEETS[i].get_size()
		for row in Art.CUTS[i]:
			assert(row.size()==5)
			for c in row: assert(Rect2(Vector2.ZERO,size).encloses(Rect2(c[0],c[1],c[2],c[3])))
	for i in 5:
		for j in 5:
			var c:=preload("res://companies.gd")
			assert(Rect2(Vector2.ZERO,c.WOLF.get_size()).encloses(c.wolf_region(i,j)))
	print("Directional and work atlas validation PASS")
	quit()
