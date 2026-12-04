// сейчас этот скрипт делает звёздное небо
// получилось не идеально но я доволен. В будущем улучшу.
// В первый раз сам пытаюсь шейдер приготовить, до этого брал
// уже готовые из инета.
shader_type sky;
uniform vec3 color1 : source_color = vec3(0.0,0.0,0.1);
uniform vec3 color2 : source_color = vec3(0.0,0.0,0.0);
uniform float starfrequency = 150;

// шум для звёзд
float cell_noise(vec3 p){
	//Рандомные большие и кривые числа. Не обращай внимания, я предпринял
	p = fract(p*vec3(443.8975,397.2973,491.1871));
	p+= dot(p.xyz,p.yzx+19.19); // ещё магическое число
	return fract(p.x*p.y*p.z);
}

// тут я хотел сделать шум туманности в небе но не успел
//float value_noise(vec3 p) {
    //vec3 i = floor(p); 
    //vec3 f = fract(p); 
    //vec3 u = f * f * (3.0 - 2.0 * f);
//}

void sky() {
	// первый слой
	vec3 movement1 = vec3(TIME * 0.00005, 0.0, TIME * 0.00005);
	vec3 star_grid1 = (EYEDIR + movement1) * starfrequency*1.3;
	vec3 star_coordinates1 = fract(star_grid1);
	float dist_to_center1 = distance(star_coordinates1,vec3(0.5));
	vec3 cell_id1 = floor(star_grid1);
	float star_chance1 = cell_noise(cell_id1);
	float star_shape1 = smoothstep(0.2,0.0,dist_to_center1);
	float star_intencity1 = star_shape1 * step(0.95,star_chance1);
	//второй точно такойже но с другой скоростью и размером звёзд
	vec3 movement2 = vec3(TIME * 0.0005, 0.0, TIME * 0.0005);
	vec3 star_grid2 = (EYEDIR + movement2) * starfrequency*0.7;
	vec3 star_coordinates2 = fract(star_grid2);
	float dist_to_center2 = distance(star_coordinates2,vec3(0.5));
	vec3 cell_id2 = floor(star_grid2);
	float star_chance2 = cell_noise(cell_id2);
	float star_shape2 = smoothstep(0.2,0.0,dist_to_center2);
	float star_intencity2 = star_shape2 * step(0.95,star_chance2);
	vec3 skycolor = mix(color1,color2,EYEDIR.y);
	
	
	COLOR = skycolor+vec3(star_intencity1+star_intencity2);
}
