extends Node
## Task 002/003: measure thousands of animated sprites on one MultiMeshInstance2D.
## Generates a placeholder 8x8 sheet in code, marches soldiers in blocks of 120,
## measures 1,000 / 5,000 / 10,000 soldiers with and without per-frame Y sorting,
## prints a table and quits.
## Run: godot --path . --disable-vsync res://tests/perf/perf.tscn
## Add "-- --shot" to also save a PNG of the 5,000-sorted case for overlap checks.

const CELL := Vector2i(48, 64)
const COLS := 8              # frames per direction
const ROWS := 8              # directions: E, SE, S, SW, W, NW, N, NE
const BLOCK := 120           # soldiers per marching block
const MARCH_SPEED := 60.0    # px per second
const ANIM_FPS := 10.0       # placeholder frame rate
const WARMUP_S := 2.0
const MEASURE_S := 10.0
const EDGE_MARGIN := 24.0
const COUNTS := [1000, 5000, 10000]
const TARGET_FPS := 60.0     # proposed target: 5,000 sorted soldiers
# Godot 4.7 MultiMesh buffer: TRANSFORM_2D stores 8 floats per instance
# ([xx, yx, 0, ox, xy, yy, 0, oy], identity rotation here) plus 4 custom
# data floats (r, g, b, a) = 12 floats per instance.
const STRIDE := 12

var _mmi: MultiMeshInstance2D
var _mm: MultiMesh
var _buf := PackedFloat32Array()   # scratch buffer, reassigned to the multimesh each frame
var _screen := Vector2(1280.0, 720.0)

var _count := 0
var _sort := false
var _pos := PackedVector2Array()
var _block_of := PackedInt32Array()
var _block_dir := PackedInt32Array()  # per block: 1 = right, -1 = left
var _order := PackedInt32Array()      # draw order: _order[slot] = soldier index
var _bucket_head := PackedInt32Array()  # one bucket per screen pixel row
var _bucket_next := PackedInt32Array()

var _case := 0
var _phase_t := 0.0
var _measuring := false
var _sort_tick := 0                # frames since case start; order refreshes every ORDER_EVERY frames
const ORDER_EVERY := 6             # task 003 step 3: recompute draw order every 6th frame

# measurement accumulators for the current case
var _frames := 0
var _time_sum := 0.0
var _worst_ms := 0.0
var _script_us := 0
var _results: Array[Dictionary] = []


func _ready() -> void:
	_screen = get_viewport().get_visible_rect().size
	_mmi = MultiMeshInstance2D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(CELL)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mmi.multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tests/perf/sheet.gdshader")
	mat.set_shader_parameter("anim_fps", ANIM_FPS)  # task 003 step 4: shader animates from TIME
	_mmi.material = mat
	_mmi.texture = _make_sheet()
	add_child(_mmi)
	_start_case()


func _process(delta: float) -> void:
	_phase_t += delta
	if _phase_t < WARMUP_S:
		_update_soldiers(delta)
		return
	if not _measuring:
		_measuring = true
		_frames = 0
		_time_sum = 0.0
		_worst_ms = 0.0
		_script_us = 0
	_update_soldiers(delta)
	_frames += 1
	_time_sum += delta
	_worst_ms = maxf(_worst_ms, delta * 1000.0)
	if _phase_t >= WARMUP_S + MEASURE_S:
		_verify_buffer()
		if _count == 5000 and _sort and "--shot" in OS.get_cmdline_user_args():
			get_viewport().get_texture().get_image().save_png("res://tests/perf/screenshot_5000_sorted.png")
			print("screenshot saved: tests/perf/screenshot_5000_sorted.png")
		_results.append({
			"count": _count,
			"sort": _sort,
			"fps": float(_frames) / _time_sum,
			"worst_ms": _worst_ms,
			"script_ms": float(_script_us) / 1000.0 / float(_frames),
		})
		_case += 1
		if _case >= COUNTS.size() * 2:
			_print_table()
			get_tree().quit()
		else:
			_start_case()


## Cases run per soldier count: unsorted first, then sorted.
func _start_case() -> void:
	_sort = _case % 2 == 1
	_count = COUNTS[int(_case / 2.0)]
	_phase_t = 0.0
	_measuring = false
	_sort_tick = 0
	_setup_soldiers(_count)
	_mm.instance_count = _count
	_mm.visible_instance_count = _count
	_buf.resize(_count * STRIDE)


func _setup_soldiers(n: int) -> void:
	_pos.resize(n)
	_block_of.resize(n)
	_order.resize(n)
	for i in n:
		_order[i] = i
	_bucket_next.resize(n)
	var rows := int(_screen.y) + 1
	_bucket_head.resize(rows)
	var n_blocks := int(ceil(float(n) / float(BLOCK)))
	_block_dir.resize(n_blocks)
	var usable_w := _screen.x - 2.0 * EDGE_MARGIN
	var usable_h := _screen.y - 2.0 * EDGE_MARGIN - 40.0
	var spacing_x := usable_w / float(BLOCK)
	for b in n_blocks:
		_block_dir[b] = 1 if b % 2 == 0 else -1
		var block_y := EDGE_MARGIN + 20.0 + (float(b) + 0.5) * usable_h / float(n_blocks)
		for j in BLOCK:
			var i := b * BLOCK + j
			if i >= n:
				break
			_block_of[i] = b
			var x := EDGE_MARGIN + fmod(float(j) * spacing_x + float(b) * 61.0, usable_w)
			_pos[i] = Vector2(x, block_y + float(i % 8))


## Bucket sort by screen Y: one bucket per pixel row, buckets scanned top to
## bottom so lower soldiers draw on top. Order within a row is arbitrary.
func _compute_order() -> void:
	var rows := _bucket_head.size()
	_bucket_head.fill(-1)
	for i in _count:
		var y := clampi(int(_pos[i].y), 0, rows - 1)
		_bucket_next[i] = _bucket_head[y]
		_bucket_head[y] = i
	var slot := 0
	for row in rows:
		var idx := _bucket_head[row]
		while idx != -1:
			_order[slot] = idx
			slot += 1
			idx = _bucket_next[idx]


func _update_soldiers(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var n := _count
	var right := _screen.x - EDGE_MARGIN
	# march; a block turns as a whole when any soldier reaches an edge
	for i in n:
		var b := _block_of[i]
		var d := _block_dir[b]
		var p := _pos[i]
		if p.x >= right and d > 0:
			_block_dir[b] = -1
		elif p.x <= EDGE_MARGIN and d < 0:
			_block_dir[b] = 1
		_pos[i] = Vector2(p.x + _block_dir[b] * MARCH_SPEED * delta, p.y)
	# instances draw in buffer order, so write them sorted by screen Y when asked
	var buf := _buf
	var o := 0
	if _sort:
		if _sort_tick % ORDER_EVERY == 0:
			_compute_order()
		_sort_tick += 1
		for slot in n:
			_write_instance(_order[slot], o, buf)
			o += STRIDE
	else:
		for i in n:
			_write_instance(i, o, buf)
			o += STRIDE
	_mm.buffer = buf
	_script_us += Time.get_ticks_usec() - t0


## Spot-check that the buffer the GPU sees matches the simulation.
func _verify_buffer() -> void:
	var bad := 0
	var step := maxi(1, _count / 8)
	for slot in range(0, _count, step):
		var src := _order[slot] if _sort else slot
		var t := _mm.get_instance_transform_2d(slot)
		if (t.origin - _pos[src]).length() > 0.01:
			bad += 1
	print("buffer verify: ", "OK" if bad == 0 else "MISMATCH x%d" % bad)


## Writes one instance at float offset o in the buffer: 8-float 2D transform
## (identity rotation, translation only) then 4 custom data floats. Custom xy
## are the animation phase offset and the direction row; the shader picks the
## frame from TIME (task 003 step 4), so scripts never compute it.
func _write_instance(src: int, o: int, buf: PackedFloat32Array) -> void:
	var p := _pos[src]
	buf[o + 0] = 1.0   # x-axis x
	buf[o + 1] = 0.0   # y-axis x
	buf[o + 2] = 0.0
	buf[o + 3] = p.x   # origin x
	buf[o + 4] = 0.0   # x-axis y
	buf[o + 5] = 1.0   # y-axis y
	buf[o + 6] = 0.0
	buf[o + 7] = p.y   # origin y
	var b := _block_of[src]
	buf[o + 8] = float(b)                        # animation phase offset
	buf[o + 9] = float(0 if _block_dir[b] > 0 else 4)  # row: E or W
	buf[o + 10] = 0.0
	buf[o + 11] = 0.0


## Placeholder sheet: 8 frame columns x 8 direction rows, 48x64 px cells.
func _make_sheet() -> ImageTexture:
	var img := Image.create(COLS * CELL.x, ROWS * CELL.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for row in ROWS:
		var base := Color.from_hsv(float(row) / float(ROWS), 0.6, 0.8)
		var dark := base.darkened(0.45)
		for col in COLS:
			var ox := col * CELL.x
			var oy := row * CELL.y
			_fill_rect(img, ox + 18, oy + 20, 12, 26, base)   # body
			_fill_rect(img, ox + 19, oy + 8, 10, 10, dark)    # head
			var stride := 20 + (col % 4) * 3                  # legs shift per frame
			_fill_rect(img, ox + stride - 14, oy + 46, 6, 16, dark)
			_fill_rect(img, ox + 42 - stride, oy + 46, 6, 16, dark)
	return ImageTexture.create_from_image(img)


func _fill_rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for py in range(y, y + h):
		for px in range(x, x + w):
			if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
				img.set_pixel(px, py, c)


func _print_table() -> void:
	var adapter := RenderingServer.get_video_adapter_name()
	print("")
	print("=== task 002 sprite perf: warmup %.0fs, measure %.0fs per case ===" % [WARMUP_S, MEASURE_S])
	print("GPU: %s | window: %dx%d | renderer: %s" % [
		adapter, int(_screen.x), int(_screen.y), RenderingServer.get_current_rendering_method()])
	print("soldiers  sort   avg_fps  worst_frame_ms  script_ms_per_frame")
	for r in _results:
		print("%8d  %-5s  %8.1f  %14.2f  %18.3f" % [
			r["count"], "on" if r["sort"] else "off", r["fps"], r["worst_ms"], r["script_ms"]])
	var target := _results.filter(func(r: Dictionary) -> bool:
		return r["count"] == 5000 and r["sort"])
	if target.is_empty():
		return
	var fps := float(target[0]["fps"])
	if fps >= TARGET_FPS:
		print("Target met: 5,000 sorted soldiers at %.1f fps (>= %.0f)." % [fps, TARGET_FPS])
	else:
		print("Target MISSED: 5,000 sorted soldiers at %.1f fps (< %.0f)." % [fps, TARGET_FPS])
