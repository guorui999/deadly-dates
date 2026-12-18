shader_type canvas_item;

// 2D 角色完整逐帧精灵着色器：支持多帧精灵表零串帧、自然呼吸、里状态与镜中人氛围光效
uniform float idle_time = 0.0;
uniform float dark_mode = 0.0;
uniform float mirror_tint = 0.0;
uniform float ghost_alpha = 1.0;
uniform float frame_count = 1.0;

void fragment() {
	vec2 uv = UV;

	// 仅在单帧待机立绘时叠加极轻微呼吸与发梢微风；逐帧行走/奔跑/蹲伏表保持原画零扭曲
	if (frame_count < 1.5) {
		float breath = sin(idle_time * 2.2) * 0.004 * smoothstep(0.18, 0.42, uv.y) * (1.0 - smoothstep(0.65, 0.90, uv.y));
		uv.x = 0.5 + (uv.x - 0.5) * (1.0 - breath);
		float edge_mask = smoothstep(0.18, 0.46, abs(uv.x - 0.5));
		float wind = sin(idle_time * 2.3 + uv.y * 5.0) * 0.003 * edge_mask * (1.0 - smoothstep(0.75, 0.98, uv.y));
		uv.x += wind;
	}

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 col = texture(TEXTURE, uv);
		if (col.a > 0.01) {
			vec3 rgb = col.rgb * vec3(0.95, 0.95, 0.98);

			// 里状态（dark_mode）：冷峻降饱和 + 暗红压迫气息
			if (dark_mode > 0.01) {
				float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
				vec3 cold = mix(rgb, vec3(lum) * vec3(0.82, 0.78, 0.88), 0.45 * dark_mode);
				cold = mix(cold, cold * vec3(1.12, 0.78, 0.80), smoothstep(0.5, 1.0, uv.y) * 0.25 * dark_mode);
				rgb = cold;
			}

			// 镜中陆沉（mirror_tint）：冷蓝银镜质感 + 细微扫描闪烁
			if (mirror_tint > 0.01) {
				float lum2 = dot(rgb, vec3(0.299, 0.587, 0.114));
				vec3 mcol = mix(rgb, vec3(lum2) * vec3(0.76, 0.88, 1.08), 0.58 * mirror_tint);
				float scan = sin(uv.y * 90.0 + idle_time * 6.0) * 0.03 * mirror_tint;
				rgb = mcol + vec3(scan);
			}

			COLOR = vec4(rgb, col.a * ghost_alpha);
		} else {
			COLOR = vec4(0.0);
		}
	}
}
