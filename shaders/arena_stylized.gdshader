shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

uniform vec4 base_color : source_color = vec4(0.22, 0.26, 0.33, 1.0);
uniform vec4 accent_color : source_color = vec4(0.30, 0.34, 0.42, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform float triplanar_scale = 0.25;
uniform float roughness : hint_range(0.0, 1.0) = 0.95;
uniform float grid_strength : hint_range(0.0, 1.0) = 0.08;
uniform float grid_size = 2.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 triplanar_sample(sampler2D tex, vec3 pos, vec3 n) {
	vec3 w = abs(n);
	w = pow(w, vec3(4.0));
	w /= (w.x + w.y + w.z + 0.0001);
	vec3 x = texture(tex, pos.yz * triplanar_scale).rgb;
	vec3 y = texture(tex, pos.xz * triplanar_scale).rgb;
	vec3 z = texture(tex, pos.xy * triplanar_scale).rgb;
	return x * w.x + y * w.y + z * w.z;
}

void fragment() {
	vec3 col = base_color.rgb;
	if (use_texture) {
		col *= triplanar_sample(albedo_tex, world_pos, world_normal);
	}
	vec2 g = abs(fract(world_pos.xz / grid_size - 0.5) - 0.5) / fwidth(world_pos.xz / grid_size);
	float line = 1.0 - min(min(g.x, g.y), 1.0);
	col = mix(col, accent_color.rgb, line * grid_strength);

	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
}
