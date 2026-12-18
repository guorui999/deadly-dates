shader_type canvas_item;

uniform float crack_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float ghost_presence : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.65, 0.78, 0.85, 0.35);

void fragment() {
	vec2 uv = UV;
	float wave = sin(uv.y * 28.0 + TIME * 2.5) * 0.004 * (0.3 + ghost_presence * 2.0);
	vec2 p = uv - vec2(0.5);
	float angle = atan(p.y, p.x);
	float radius = length(p);

	// 放射状镜面裂纹
	float rays = abs(sin(angle * 7.0 + radius * 12.0));
	float crack = smoothstep(0.96 - crack_intensity * 0.12, 0.99, rays) * crack_intensity;

	vec4 base = tint_color;
	// 扫光反射
	float sheen = smoothstep(0.42, 0.5, sin((uv.x + uv.y) * 4.0 + TIME * 0.7 + wave * 20.0)) * 0.12;
	base.rgb += vec3(sheen);

	// 裂面女鬼渗血红丝
	vec3 ghost_col = mix(vec3(0.08, 0.02, 0.03), vec3(0.62, 0.08, 0.1), crack);
	base.rgb = mix(base.rgb, ghost_col, ghost_presence * 0.65 + crack * 0.7);
	base.a = clamp(base.a + crack * 0.5 + ghost_presence * 0.25, 0.0, 0.95);

	COLOR = base;
}
