shader_type canvas_item;

// 2.5D 角色多帧精灵着色器：支持多行多列精灵表零串帧、待机自然呼吸与发梢微风、里状态与镜中人氛围光效
uniform float idle_time = 0.0;
uniform float dark_mode = 0.0;
uniform float mirror_tint = 0.0;
uniform float ghost_alpha = 1.0;
uniform float frame_count = 1.0;
uniform float vframe_count = 1.0;
uniform float is_idle = 1.0;

void fragment() {
	vec2 uv = UV;

	// 在单帧或 2.5D 待机状态（is_idle > 0.5）时，按单元格局部 UV 叠加极轻微呼吸与发梢微风，绝不串帧
	if (is_idle > 0.5) {
		vec2 grid = vec2(max(1.0, frame_count), max(1.0, vframe_count));
		vec2 cell_id = floor(uv * grid);
		vec2 local_uv = fract(uv * grid);

		float breath = sin(idle_time * 2.2) * 0.004 * smoothstep(0.18, 0.42, local_uv.y) * (1.0 - smoothstep(0.65, 0.90, local_uv.y));
		local_uv.x = 0.5 + (local_uv.x - 0.5) * (1.0 - breath);
		float edge_mask = smoothstep(0.18, 0.46, abs(local_uv.x - 0.5));
		float wind = sin(idle_time * 2.3 + local_uv.y * 5.0) * 0.0028 * edge_mask * (1.0 - smoothstep(0.75, 0.98, local_uv.y));
		local_uv.x = clamp(local_uv.x + wind, 0.002, 0.998);

		uv = (cell_id + local_uv) / grid;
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
