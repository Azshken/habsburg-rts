shader_type canvas_item;
uniform vec2 sheet = vec2(8.0, 8.0); // frames, directions
uniform float anim_fps = 10.0;       // task 003 step 4: frame picked in shader from TIME

void vertex() {
    vec2 uv = vec2(UV.x, 1.0 - UV.y); // QuadMesh is flipped in 2D
    // task 003 step 4: animation frame from TIME + per-instance phase offset;
    // scripts only write the offset (custom.x) and direction row (custom.y).
    float frame = mod(floor(TIME * anim_fps) + INSTANCE_CUSTOM.x, sheet.x);
    UV = vec2((uv.x + frame) / sheet.x, (uv.y + INSTANCE_CUSTOM.y) / sheet.y);
}
