class_name IsoGrid
extends RefCounted
## تحويل إحداثيات الشبكة الإيزومترك <-> إحداثيات العالم.
## Tile <-> world maths for a 2:1 isometric grid. Pure functions, easy to test.

const TILE_W := 128.0
const TILE_H := 64.0
const HALF_W := TILE_W * 0.5
const HALF_H := TILE_H * 0.5

static func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(float(tile.x - tile.y) * HALF_W, float(tile.x + tile.y) * HALF_H)

static func world_to_tile(world: Vector2) -> Vector2i:
	var a := world.x / HALF_W
	var b := world.y / HALF_H
	return Vector2i(int(roundf((b + a) * 0.5)), int(roundf((b - a) * 0.5)))

static func in_bounds(tile: Vector2i, w: int, h: int) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < w and tile.y < h

static func grid_bounds(w: int, h: int) -> Rect2:
	var top := tile_to_world(Vector2i(0, 0))
	var right := tile_to_world(Vector2i(w - 1, 0))
	var left := tile_to_world(Vector2i(0, h - 1))
	var bottom := tile_to_world(Vector2i(w - 1, h - 1))
	var min_x := left.x - HALF_W
	var max_x := right.x + HALF_W
	var min_y := top.y - HALF_H
	var max_y := bottom.y + HALF_H
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))
