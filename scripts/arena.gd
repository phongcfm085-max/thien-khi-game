extends RefCounted
const CENTER=Vector2(672,400)
const RADIUS=Vector2(514,187)
func blocked(p:Vector2,r=8.0):
	return ((p-CENTER)/(RADIUS-Vector2.ONE*r)).length_squared()>1
func slide(p:Vector2,v:Vector2,r=8.0):
	var radii=RADIUS-Vector2.ONE*r
	return CENTER+((p+v-CENTER)/radii).limit_length(1)*radii
func route(_p,q): return PackedVector2Array([slide(CENTER,q-CENTER)])
func clear_way(_p,_q,_r): return true
