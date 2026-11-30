shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D cloud_masks : repeat_disable, filter_linear;
uniform vec4 sun_color : source_color = vec4(0.6028359, 0.5256737, 0.30695117, 1.0);
uniform float energy : hint_range(0.0, 2.0, 0.01) = 0.6;
uniform vec4 ambient_color : source_color = vec4(1.0);
uniform float cloud_time = 0.0;
uniform float frequency : hint_range(0.0, 20.0, 0.1) = 1.0;

// Each atlas tile is an original 300 x 256 light mask, sampled four times a second.
const vec2 MASK_SIZE = vec2(300.0, 256.0);
const vec2 GRID_SIZE = vec2(12.0, 16.0);
const float FRAME_COUNT = 192.0;

float sample_mask(float frame, vec2 source_pixel) {
    vec2 tile = vec2(mod(frame, GRID_SIZE.x), floor(frame / GRID_SIZE.x));
    vec2 atlas_uv = (tile + source_pixel / MASK_SIZE) / GRID_SIZE;
    return textureLod(cloud_masks, atlas_uv, 0.0).r;
}

void fragment() {
    float frame = mod(cloud_time * frequency, FRAME_COUNT);
    vec2 pixel = clamp(UV * MASK_SIZE, vec2(0.5), MASK_SIZE - vec2(0.5));
    float current = sample_mask(floor(frame), pixel);
    float next = sample_mask(mod(floor(frame) + 1.0, FRAME_COUNT), pixel);
    float sunlight = mix(current, next, fract(frame));

    vec4 scene = textureLod(scene_color, SCREEN_UV, 0.0);
    vec3 surface_color = scene.rgb / max(ambient_color.rgb, vec3(0.001));
    COLOR = vec4(scene.rgb + surface_color * sun_color.rgb * energy * sunlight, scene.a);
}
