class_name BookPage
extends MeshInstance3D
@export var viewport: SubViewport

func _ready() -> void:
	add_to_group("book_pages")

func raycast(origin: Vector3, dir: Vector3) -> Dictionary:
	var quad := mesh as QuadMesh
	if quad == null or viewport == null:
		return {}

	var xf := global_transform
	var normal := xf.basis.z.normalized()
	if dir.dot(normal) >= 0.0:
		return {}

	var hit = Plane(normal, xf.origin).intersects_ray(origin, dir)
	if hit == null:
		return {}

	var local: Vector3 = xf.affine_inverse() * (hit as Vector3)
	var uv := Vector2(local.x / quad.size.x + 0.5, 0.5 - local.y / quad.size.y)
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return {}

	return { "pos": uv * Vector2(viewport.size), "dist": origin.distance_to(hit as Vector3) }
