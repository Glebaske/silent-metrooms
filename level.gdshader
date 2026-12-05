shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

// Количество уровней цвета (32 = классический 16-битный цвет PS2)
uniform float color_depth : hint_range(8.0, 64.0) = 32.0;
// Сила сетки дизеринга (зернистости на градиентах и в тумане)
uniform float dither_strength : hint_range(0.0, 2.0) = 1.0;
// Лёгкое горизонтальное размытие (эффект подключения к старому ТВ)
uniform float composite_blur : hint_range(0.0, 2.0) = 0.6;

// Матрица дизеринга Байера 4x4
float bayer4x4(vec2 pos) {
	int x = int(mod(pos.x, 4.0));
	int y = int(mod(pos.y, 4.0));
	int index = x + y * 4;
	
	const float matrix[16] = float[16](
		 0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0,  4.0/16.0, 14.0/16.0,  6.0/16.0,
		 3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0,  7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return matrix[index] - 0.5;
}

void fragment() {
	vec2 pixel_size = SCREEN_PIXEL_SIZE;
	
	// 1. Лёгкое горизонтальное смешивание пикселей (композитный сигнал PS2)
	vec3 col = texture(screen_texture, SCREEN_UV).rgb * 0.6;
	col += texture(screen_texture, SCREEN_UV + vec2(pixel_size.x * composite_blur, 0.0)).rgb * 0.2;
	col += texture(screen_texture, SCREEN_UV - vec2(pixel_size.x * composite_blur, 0.0)).rgb * 0.2;
	
	// 2. Накладываем матрицу дизеринга по экранным пикселям
	vec2 screen_pos = FRAGCOORD.xy;
	float dither = bayer4x4(screen_pos) * (dither_strength / color_depth);
	col += vec3(dither);
	
	// 3. Ограничиваем палитру до 16-битного формата PS2
	col = floor(col * color_depth + 0.5) / color_depth;
	
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
