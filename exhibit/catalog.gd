extends RefCounted

# Durations in local playback seconds, with the standalone showcase last.
const CLIP_DURATIONS := [10.0, 10.5, 10.0, 9.0, 10.0, 11.0, 10.5, 8.0]
const POLISH_AT := [6.0, 6.0, 6.0, 5.0, 5.0, 6.0, 6.0]
const NAMES := ["红宝石", "祖母绿", "蓝宝石", "萤石", "欧泊", "钻石", "啤酒色石英", "展柜"]
const ENGLISH := ["Ruby", "Emerald", "Sapphire", "Fluorite", "Opal", "Diamond", "Quartz Beer"]
const FORMULAS := ["Al₂O₃", "Be₃Al₂Si₆O₁₈", "Al₂O₃", "CaF₂", "SiO₂ · nH₂O", "C", "SiO₂"]
const INKS := ["963349", "32684c", "384b8c", "70508e", "386e70", "525563", "80501f", "55545b"]
const NOTES := [
	"观察红色小面怎样逐片露出，再在抛光的一刻变亮。转动样本，对比相邻刻面的明暗。",
	"留意长方轮廓的四个削角。转动样本时，平行的阶梯刻面会依次映出窄长的亮带。",
	"蓝宝石与红宝石同属刚玉。本作把轮廓压扁，用深蓝暗面和冷白倒影表现另一种切磨效果。",
	"沿四条腰棱看上下两个锥体。紫色和青色在大块三角面间交替，大平面让转动方向更容易辨认。",
	"先看蛋面上的白色反光，再转动欧泊。石内不同深度的彩斑会依次亮起，有些转过一个角度就消失了。",
	"侧面能看到冠部、腰棱和尖底。黑白反射交错，少量彩色亮边用来表现钻石的火彩。",
	"看毛坯两端先收出椭圆，再看台面周围的小面逐组出现。抛光后转动标本，观察蜜金色台面下的倒影。",
	"七枚标本沿三层台阶落位，随后玻璃罩下降。拖动画面，可以从另一侧看它们的切形和投影。"
]

const EXHIBIT_COUNT := len(ENGLISH)
const SHOWCASE_INDEX := EXHIBIT_COUNT
const CUTS := ["截角二十面体", "八角阶梯式", "垫形切割", "正八面体", "椭圆蛋面", "圆形明亮式", "椭圆混合式"]
const EXHIBIT_NOTES := [
	"沿五边形和六边形之间的交线转动，深红的切面会交替映出灯箱。",
	"狭长的阶梯面一层层接住光，亮带在深绿色之间移动。",
	"宽阔的冠部切面下，蓝色的内部倒影随角度交错。",
	"上下两个锥体共用一圈腰棱，八块三角面映出不同深浅的紫色。",
	"转动乳白色蛋面，石内不同深度的晶区会依次闪出绿、蓝和橘红。",
	"冠部和亭部的刻面来回反射光线，亮暗交界处可以看到彩色火彩。",
	"正面看宽台面里的麦芽金色。轻轻转动，两端的小刻面会在栗褐、琥珀色和浅金之间交替。"
]

static func clip_duration(index: int) -> float:
	return CLIP_DURATIONS[index]

static func exhibit_name(index: int) -> String:
	return NAMES[index]

static func exhibit_english(index: int) -> String:
	return ENGLISH[index]

static func exhibit_cut(index: int) -> String:
	return CUTS[index]

static func exhibit_note(index: int) -> String:
	return EXHIBIT_NOTES[index]
