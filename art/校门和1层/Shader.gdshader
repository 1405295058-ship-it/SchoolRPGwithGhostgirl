shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_texture :
    hint_screen_texture, filter_nearest, repeat_disable;

uniform sampler2D noise_texture :
    repeat_enable, filter_linear;

uniform vec2 wind_speed = vec2(0.008, 0.003);
uniform float evolution_speed = 0.005;

uniform float cloud_size = 15000.0;

uniform float light_energy : hint_range(0.0, 2.0) = 0.3;
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.1;

uniform float dark_threshold = 0.35;
uniform float light_threshold = 0.65;

uniform vec3 light_color : source_color =
    vec3(1.0, 0.95, 0.82);

uniform vec3 shadow_tint : source_color =
    vec3(0.90, 0.95, 1.0);

varying vec2 world_position;


void vertex() {
    world_position = (
        MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)
    ).xy;
}


void fragment() {
    vec2 uv = world_position / cloud_size;
    vec2 movement = TIME * wind_speed;

    // 第一层噪声：主要云层移动
    float n1 = texture(
        noise_texture, uv + movement
    ).r;

    // 第二层噪声：模拟云层聚散
    float n2 = texture(
        noise_texture,
        uv * 1.3 + movement * 0.8
        + vec2(TIME * evolution_speed, 0.37)
    ).r;

    float noise_value = mix(n1, n2, 0.4);

    // 控制明暗对比
    float sunlight = smoothstep(
        dark_threshold, light_threshold, noise_value
    );

    // 读取原始游戏画面
    vec3 scene = texture(screen_texture, SCREEN_UV).rgb;

    // 阴影区域
    vec3 shadow = scene * shadow_tint
        * (1.0 - shadow_strength);

    // 阳光区域
    vec3 light = scene * (vec3(1.0)
        + light_color * light_energy);

    // 混合阳光和阴影
    vec3 result = mix(shadow, light, sunlight);

    COLOR = vec4(result, 1.0);
}