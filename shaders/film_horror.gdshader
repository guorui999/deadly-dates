shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float grain_intensity : hint_range(0.0, 0.3) = 0.055;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.65;
uniform float chromatic_aberration : hint_range(0.0, 0.02) = 0.0018;
uniform float blood_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float decay_darkness : hint_range(0.0, 0.7) = 0.0;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float drunk_wobble : hint_range(0.0, 1.0) = 0.0;
uniform float letterbox : hint_range(0.0, 0.16) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	if (letterbox > 0.001 && (uv.y < letterbox || uv.y > 1.0 - letterbox)) {
		COLOR = vec4(0.015, 0.015, 0.02, 1.0);
	} else {
		// 宿醉晕眩晃动与重影（Day 1 序幕）
		if (drunk_wobble > 0.01) {
			uv.x += sin(TIME * 1.9 + uv.y * 6.0) * 0.009 * drunk_wobble;
			uv.y += cos(TIME * 1.4 + uv.x * 5.0) * 0.007 * drunk_wobble;
		}

		vec2 centered = uv - vec2(0.5);
		float dist = length(centered);

		// 恐怖故障条纹
		if (glitch_amount > 0.01) {
			float line = floor(uv.y * 90.0);
			float n = rand(vec2(line, floor(TIME * 24.0)));
			if (n > 1.0 - glitch_amount * 0.35) {
				uv.x += (rand(vec2(TIME, line)) - 0.5) * 0.04 * glitch_amount;
			}
		}

		// 色差与宿醉重影
		float ca = chromatic_aberration * (1.0 + blood_pulse * 2.5 + glitch_amount * 4.0 + drunk_wobble * 3.0) * dist;
		float r = texture(screen_texture, uv + vec2(ca, 0.0)).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, uv - vec2(ca, 0.0)).b;
		vec3 col = vec3(r, g, b);

		if (drunk_wobble > 0.05) {
			vec3 ghost = texture(screen_texture, uv + vec2(0.012 * drunk_wobble, 0.005 * drunk_wobble)).rgb;
			col = mix(col, ghost, 0.32 * drunk_wobble);
		}

		// 胶片微颗粒
		float grain = (rand(uv * vec2(1280.0, 720.0) + vec2(TIME * 37.0, TIME * 19.0)) - 0.5) * grain_intensity;
		col += vec3(grain);

		// 冷青/暖锈对比色调
		col = mix(col, vec3(col.r * 0.96, col.g * 1.01, col.b * 1.04), 0.25);

		// 暗角与七日机能衰退
		float vig = smoothstep(0.32, 0.92, dist) * (vignette_strength + decay_darkness * 0.65 + drunk_wobble * 0.35);
		col *= clamp(1.0 - vig, 0.06, 1.0);

		// 心跳/流鼻血红晕边缘
		float red_edge = smoothstep(0.35, 0.85, dist) * blood_pulse * 0.55;
		col = mix(col, vec3(0.58, 0.04, 0.06), red_edge);

		COLOR = vec4(col, 1.0);
	}
}
