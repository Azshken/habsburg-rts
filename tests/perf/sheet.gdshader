shader_type canvas_item;
uniform vec2 sheet = vec2(8.0, 8.0); // frames, directions

void vertex() {
    vec2 uv = vec2(UV.x, 1.0 - UV.y); // QuadMesh is flipped in 2D
    UV = (uv + INSTANCE_CUSTOM.xy) / sheet; // xy = frame, row
}
