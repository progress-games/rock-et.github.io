shader_type canvas_item;

uniform vec2[10] repairs;
uniform float repair_size;
uniform float modulate = 0.;
uniform float atlas_offset = 10;

uniform float width = 2.;
uniform bool inside = false;
uniform vec4 color: source_color = vec4(1., 1., .99, 1.);

bool hasContraryNeighbour(vec2 uv, vec2 texture_pixel_size, sampler2D texture) {
	for (float i = -ceil(width); i <= ceil(width); i++) {
		float x = abs(i) > width ? width * sign(i) : i;
		float offset;

		offset = width - abs(x);

		for (float j = -ceil(offset); j <= ceil(offset); j++) {
			float y = abs(j) > offset ? offset * sign(j) : j;
			vec2 xy = uv + texture_pixel_size * vec2(x, y);

			if ((xy != clamp(xy, vec2(0.0), vec2(1.0)) || texture(texture, xy).a * modulate <= 0.0) == inside) {
				return true;
			}
		}
	}

	return false;
}

void fragment() {
	vec2 uv = UV;

	vec2 texture_pixel_size = vec2(1.0) / (vec2(1.0) / TEXTURE_PIXEL_SIZE + vec2(width * 2.0));

	uv = (uv - texture_pixel_size * width) * TEXTURE_PIXEL_SIZE / texture_pixel_size;

	if (uv != clamp(uv, vec2(0.0), vec2(1.0))) {
		COLOR.a = 0.0;
	} else {
		COLOR = texture(TEXTURE, uv);
	}

	if ((COLOR.a > 0.0) == inside && hasContraryNeighbour(uv, TEXTURE_PIXEL_SIZE, TEXTURE)) {
		COLOR.rgb = inside ? mix(COLOR.rgb, color.rgb, color.a) : color.rgb;
		COLOR.a += (1.0 - COLOR.a) * color.a;
	}
	if (COLOR != vec4(1., 1., .99, 1.)) {
		COLOR.a *= 0.01;
		for (int i = 0; i < 10; i++) {
			if (repairs[i].x == 0. && repairs[i].y == 0.) {
				continue;
			}
			if (distance(repairs[i], UV) <= repair_size) {
				COLOR.a /= 0.01;
			}
		}
	}
}


