class_name MazeLayoutImage
extends RefCounted

var image: Image
var cell_px: Vector2i
var pitch: Vector2i
var offset: Vector2i = Vector2i.ZERO
var has_exit: bool = false
var exit_pos: Vector2i = Vector2i.ZERO


@warning_ignore("integer_division")
static func generate(maze: MazeData, cell_tex: Texture2D, corridor_tex: Texture2D,
		exit_tex: Texture2D = null, exit_cell: Vector2i = Vector2i.ZERO,
		connect_exit: bool = true) -> MazeLayoutImage:
	var layout := MazeLayoutImage.new()

	var cell_img := _readable(cell_tex)
	var n_img := _readable(corridor_tex)
	var e_img := _copy(n_img)
	e_img.rotate_90(CLOCKWISE)
	var s_img := _copy(n_img)
	s_img.rotate_180()
	var w_img := _copy(n_img)
	w_img.rotate_90(COUNTERCLOCKWISE)

	var stubs := [
		{ "bit": MazeData.N, "img": n_img },
		{ "bit": MazeData.E, "img": e_img },
		{ "bit": MazeData.S, "img": s_img },
		{ "bit": MazeData.W, "img": w_img },
	]

	layout.cell_px = cell_img.get_size()
	layout.pitch = layout.cell_px
	var corr_size: Vector2i = n_img.get_size()
	var corr_offset: Vector2i = (layout.cell_px - corr_size) / 2  # 0 when both tiles are 32x32

	var exit_img: Image = _readable(exit_tex) if exit_tex else null
	if exit_img:
		layout.offset = Vector2i(0, maxi(layout.pitch.y, exit_img.get_height()))

	var img := Image.create_empty(
		maze.width * layout.pitch.x,
		maze.height * layout.pitch.y + layout.offset.y,
		false, Image.FORMAT_RGBA8)

	var cell_rect := Rect2i(Vector2i.ZERO, layout.cell_px)
	var corr_rect := Rect2i(Vector2i.ZERO, corr_size)

	for y in range(maze.height):
		for x in range(maze.width):
			img.blend_rect(cell_img, cell_rect,
				layout.offset + Vector2i(x * layout.pitch.x, y * layout.pitch.y))

	for y in range(maze.height):
		for x in range(maze.width):
			var c := Vector2i(x, y)
			var origin := layout.offset + Vector2i(x * layout.pitch.x, y * layout.pitch.y) + corr_offset
			for s in stubs:
				if maze.can_move(c, s["bit"]):
					img.blend_rect(s["img"], corr_rect, origin)

	if exit_img:
		var pos := Vector2i(
			exit_cell.x * layout.pitch.x + (layout.cell_px.x - exit_img.get_width()) / 2,
			layout.offset.y - exit_img.get_height())
		layout.exit_pos = pos
		layout.has_exit = true

		if connect_exit:
			var south_pos := pos + Vector2i(
				(exit_img.get_width() - s_img.get_width()) / 2,
				exit_img.get_height() - s_img.get_height())
			img.blend_rect(s_img, corr_rect, south_pos)

			var cell_origin := layout.offset \
				+ Vector2i(exit_cell.x * layout.pitch.x, exit_cell.y * layout.pitch.y) + corr_offset
			img.blend_rect(n_img, corr_rect, cell_origin)

	layout.image = img
	return layout


func cell_to_pixel(cell: Vector2) -> Vector2:
	return Vector2(offset) + Vector2(cell.x * pitch.x, cell.y * pitch.y) + Vector2(cell_px) * 0.5


func to_texture() -> ImageTexture:
	return ImageTexture.create_from_image(image)


static func _copy(src: Image) -> Image:
	var dst := Image.new()
	dst.copy_from(src)
	return dst


static func _readable(tex: Texture2D) -> Image:
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
