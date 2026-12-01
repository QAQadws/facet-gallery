extends RefCounted

# Durations in local playback seconds, with the standalone showcase last.
const CLIP_DURATIONS := [10.0, 10.5, 10.0, 9.0, 10.0, 11.0, 10.5, 10.5, 11.0, 10.0, 10.5, 9.5]
const POLISH_AT := [6.0, 6.0, 6.0, 5.0, 5.0, 6.0, 6.0, 6.0, 6.3, 5.6, 5.9]
const NAMES := ["红宝石", "祖母绿", "蓝宝石", "萤石", "欧泊", "钻石", "啤酒色石英",
	"紫锂辉石", "坦桑石", "猫眼石", "孔雀石", "展柜"]
const ENGLISH := ["Ruby", "Emerald", "Sapphire", "Fluorite", "Opal", "Diamond", "Quartz Beer",
	"Kunzite", "Tanzanite", "Cats Eye", "Malachite"]
const FORMULAS := ["Al₂O₃", "Be₃Al₂Si₆O₁₈", "Al₂O₃", "CaF₂", "SiO₂ · nH₂O", "C", "SiO₂",
	"LiAlSi₂O₆", "Ca₂Al₃Si₃O₁₂(OH)", "平行纤维包体", "Cu₂CO₃(OH)₂"]
const INKS := ["963349", "32684c", "384b8c", "70508e", "386e70", "525563", "80501f",
	"805774", "414f96", "73602c", "246344", "55545b"]
const NOTES := [
	"观察红色小面怎样逐片露出，再在抛光的一刻变亮。转动样本，对比相邻刻面的明暗。",
	"留意长方轮廓的四个削角。转动样本时，平行的阶梯刻面会依次映出窄长的亮带。",
	"蓝宝石与红宝石同属刚玉。本作把轮廓压扁，用深蓝暗面和冷白倒影表现另一种切磨效果。",
	"沿四条腰棱看上下两个锥体。紫色和青色在大块三角面间交替，大平面让转动方向更容易辨认。",
	"先看蛋面上的白色反光，再转动欧泊。石内不同深度的彩斑会依次亮起，有些转过一个角度就消失了。",
	"侧面能看到冠部、腰棱和尖底。黑白反射交错，少量彩色亮边用来表现钻石的火彩。",
	"看毛坯两端先收出椭圆，再看台面周围的小面逐组出现。抛光后转动标本，观察蜜金色台面下的倒影。",
	"先看长边的平行阶梯，再看四角的削面。抛光后缓缓侧转，浅粉紫的长面和两端较深的倒影会交换明暗。",
	"沿三条弧边寻找三角台面。抛光后轻转石身，可透过台面看见亭部刻面的蓝紫色倒影。",
	"浅磨面逐圈收拢成弧顶。抛光后固定石身，按住 Shift 横向拖动主灯，观察细亮带怎样扫过金绿色的石体。",
	"观察水滴尖和圆底怎样从毛坯中磨出。抛光后转到侧面，沿一条深绿纹看它绕过弧顶，再用主灯追踪表面倒影。",
	"十一枚标本依次落上三层台阶。拖动展柜绕到侧面，可比较透明刻面宝石和弧面标本的厚度与投影。"
]

const EXHIBIT_COUNT := len(ENGLISH)
const SHOWCASE_INDEX := EXHIBIT_COUNT
const CUTS := ["截角二十面体", "八角阶梯式", "垫形切割", "正八面体", "椭圆蛋面", "圆形明亮式", "椭圆混合式",
	"长方削角阶梯式", "弧边三角明亮式", "椭圆蛋面", "水滴蛋面"]
const EXHIBIT_NOTES := [
	"沿五边形和六边形之间的交线转动，深红的切面会交替映出灯箱。",
	"狭长的阶梯面一层层接住光，亮带在深绿色之间移动。",
	"宽阔的冠部切面下，蓝色的内部倒影随角度交错。",
	"上下两个锥体共用一圈腰棱，八块三角面映出不同深浅的紫色。",
	"转动乳白色蛋面，石内不同深度的晶区会依次闪出绿、蓝和橘红。",
	"冠部和亭部的刻面来回反射光线，亮暗交界处可以看到彩色火彩。",
	"正面看宽台面里的麦芽金色。轻轻转动，两端的小刻面会在栗褐、琥珀色和浅金之间交替。",
	"顺着长边看粉紫色的平行亮带。轻轻侧转，一层阶梯暗下去，相邻的一层便接住光。",
	"三个圆肩围出蓝紫色台面。转过一个角度，亭部倒影会穿过台面，边上的小刻面也随之闪亮。",
	"固定石身，按住 Shift 横向拖动主灯。看金绿色弧顶上的细亮带向哪一侧移动。",
	"沿一条绿纹转动水滴形石身，看它怎样绕过圆底。移动主灯，白色倒影会从纹带上掠过。"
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
