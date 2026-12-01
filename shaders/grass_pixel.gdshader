shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

global uniform vec3 posicao_jogador;

uniform sampler2D textura_grama : source_color, filter_nearest;
uniform float forca_vento = 0.15;
uniform float velocidade_vento = 2.0;
uniform float raio_interacao = 1.2;
uniform float forca_empurrao = 0.6;

void vertex() {
	// Base presa ao chão (UV.y = 1 base, UV.y = 0 topo)
	float peso_topo = 1.0 - UV.y;

	// Posição mundial do tufo (origem da instância)
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;

	// Vento assíncrono por instância (onda senoidal)
	float fase = world_pos.x * 0.7 + world_pos.z * 0.9;
	float vento = sin(TIME * velocidade_vento + fase) * forca_vento;
	float vento2 = cos(TIME * (velocidade_vento * 0.7) + fase * 1.3) * forca_vento * 0.5;
	VERTEX.x += (vento + vento2) * peso_topo;
	VERTEX.z += vento2 * 0.6 * peso_topo;

	// Interação com jogador (empurrão horizontal + leve amassamento)
	vec2 delta_xz = world_pos.xz - posicao_jogador.xz;
	float dist = length(delta_xz);
	if (dist < raio_interacao) {
		float influencia = (1.0 - (dist / raio_interacao)) * peso_topo;
		vec2 dir = dist > 0.001 ? normalize(delta_xz) : vec2(0.0, 1.0);
		VERTEX.x += dir.x * influencia * forca_empurrao;
		VERTEX.z += dir.y * influencia * forca_empurrao;
		VERTEX.y -= influencia * forca_empurrao * 0.35;
	}
}

void fragment() {
	vec4 tex = texture(textura_grama, UV);
	ALBEDO = tex.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
