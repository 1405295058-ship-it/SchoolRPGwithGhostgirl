shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D cloud_masks : repeat_disable, filter_linear;
uniform vec4 sun_color : source_color = vec4(0.6028359, 0.5256737, 0.30695117, 1.0);
uniform float energy : hint_range(0.0, 2.0, 0.01) = 0.6;
uniform vec4 ambient_color : source_color = vec4(1.0);
uniform float cloud_time = 0.0;
uniform float frequency : hint_range(0.0, 20.0, 0.1) = 1.0;

// Both at zero restore the original mask. Keep energy on the parent Node2D.
uniform float shrink_px : hint_range(0.0, 3.0, 0.1) = 1.5;
uniform float center_dim : hint_range(0.0, 0.45, 0.01) = 0.25;

const vec2 MASK_SIZE = vec2(300.0, 256.0);
const vec2 GRID_SIZE = vec2(12.0, 16.0);
const float FRAME_COUNT = 192.0;

float sample_mask(vec2 tile, vec2 source_pixel) {
	// Clamp each tap inside its own frame, including the four offset taps.
	vec2 p = clamp(source_pixel, vec2(0.5), MASK_SIZE - vec2(0.5));
	vec2 atlas_uv = (tile + p / MASK_SIZE) / GRID_SIZE;
	return textureLod(cloud_masks, atlas_uv, 0.0).r;
}

float narrow_mask(float frame, vec2 p) {
	vec2 tile = vec2(mod(frame, GRID_SIZE.x), floor(frame / GRID_SIZE.x));
	float base = sample_mask(tile, p);
	if (shrink_px <= 0.0) {
		return base;
	}
	vec2 dx = vec2(shrink_px, 0.0);
	vec2 dy = vec2(0.0, shrink_px);
	float horizontal = min(sample_mask(tile, p - dx), sample_mask(tile, p + dx));
	float vertical = min(sample_mask(tile, p - dy), sample_mask(tile, p + dy));
	float inner = min(base, min(horizontal, vertical));
	// Retain a little of the original fringe for a softer transition.
	return mix(base, inner, 0.8);
}

void fragment() {
	float frame = mod(cloud_time * frequency, FRAME_COUNT);
	vec2 pixel = clamp(UV * MASK_SIZE, vec2(0.5), MASK_SIZE - vec2(0.5));
	float current = narrow_mask(floor(frame), pixel);
	float following = narrow_mask(mod(floor(frame) + 1.0, FRAME_COUNT), pixel);
	float sunlight = mix(current, following, fract(frame));

	// Only compress the upper half. A white mask contributes 1 - center_dim.
	sunlight -= center_dim * max(2.0 * sunlight - 1.0, 0.0);

	vec4 scene = textureLod(scene_color, SCREEN_UV, 0.0);
	vec3 surface_color = scene.rgb / max(ambient_color.rgb, vec3(0.001));
	COLOR = vec4(scene.rgb + surface_color * sun_color.rgb * energy * sunlight, scene.a);
}
