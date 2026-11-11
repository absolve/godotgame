shader_type canvas_item;

// 4 槽调色板置换：把贴图中接近 source_colors[i] 的像素替换为 target_colors[i]。
// 用于马里奥形态换色（普通/火焰）等，无需重画素材。
uniform vec4 source_colors[4] : source_color;
uniform vec4 target_colors[4] : source_color;
// 颜色匹配容差（欧氏距离），过小则换不到色，过大易误伤相近色
uniform float tolerance : hint_range(0.0, 1.0) = 0.22;

void fragment() {
	vec4 spriteColor = texture(TEXTURE, UV);
	vec4 result = spriteColor;

	if (spriteColor.a > 0.0) {
		float toleranceSquared = tolerance * tolerance;
		float bestDistance = toleranceSquared;
		int bestSlot = -1;
		for (int i = 0; i < 4; i++) {
			float slotDistance = distance(spriteColor.rgb, source_colors[i].rgb);
			if (slotDistance < bestDistance) {
				bestDistance = slotDistance;
				bestSlot = i;
			}
		}
		if (bestSlot >= 0) {
			result = vec4(target_colors[bestSlot].rgb, spriteColor.a * target_colors[bestSlot].a);
		}
	}

	COLOR = result;
}
