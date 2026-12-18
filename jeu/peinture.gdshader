// Repeint une voiture : les pixels de la teinte d'origine (le vert ou le bleu des rendus 3D) prennent la couleur
// de la marque du joueur, en gardant l'ombre et les reflets du rendu. Chromes, vitres, pneus et phares ne bougent pas.
shader_type canvas_item;

uniform float teinte_source = 0.42;      // teinte de la peinture d'origine (0 à 1)
uniform float valeur_source = 0.31;      // sa luminosité de base
uniform vec3 cible = vec3(0.56, 0.16, 0.13);

vec3 tsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-6)), d / (q.x + 1e-6), q.x);
}

varying vec4 teinte_sommet;

void vertex() {
	teinte_sommet = COLOR;              // la couleur du nœud (fondus, transparence), sans la texture
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 h = tsv(c.rgb);
	float ecart = abs(h.x - teinte_source);
	ecart = min(ecart, 1.0 - ecart);
	float m = (1.0 - smoothstep(0.05, 0.11, ecart)) * smoothstep(0.16, 0.34, h.y);
	float k = h.z / valeur_source;                       // 1 sur la peinture de base, plus sur les reflets
	vec3 neuf = cible * min(k, 1.0);
	neuf = mix(neuf, vec3(1.0), clamp((k - 1.0) * 0.45, 0.0, 0.7) * (1.0 - 0.5 * max(cible.r, max(cible.g, cible.b))));
	neuf += vec3(max(k - 1.0, 0.0) * 0.10);
	c.rgb = mix(c.rgb, clamp(neuf, 0.0, 1.0), m);
	COLOR = c * teinte_sommet;
}
