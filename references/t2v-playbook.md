# 大明那些事 · 文生视频（去 AI 感）执行手册（references/t2v-playbook.md）

> 来源：《大明那些事 · AI 历史短视频完整工作流 v3.4》下篇（生效 2026-12-30）。
> 配套：`references/workflow.md`（项目与工作流）、`references/case-ep01.md`（第一集全流程实战）；通用分镜表模板/校验脚本见 `video-storyboard` skill。
> 适用：16:9 横屏、真人写实电影感、历史人物解说短片（无对白、旁白驱动）。
> 一句话原则：**去 AI 感不是加一个「电影感」滤镜，而是让每一帧都像「一个摄制组在真实时空里用摄影机拍到的」——焦段、光圈、景深、光位、空气、运动、服化道、颗粒、声音，每一项都要写成具体参数，而不是「史诗」「震撼」「大片感」这类空话。** 这些参数在分镜表里就是硬字段：`焦段(mm)`、`光圈`、`景深（焦点与虚化）`、`光线`、`空气与生活痕迹`、`主体表演`、`人物固定`、`场景固定`、`画面质感`（见 `video-storyboard/references/storyboard-spec.md`）。

---
## 0. 怎么用这本手册
1. 做一集之前：先写本集的**角色锁**和**场景锁**（第 7.3 节），整集所有提示词逐字粘贴，不许改写。
2. 做每一个镜头：按第 8 节「五段公式」写提示词 → 先出首帧图 → 图生视频 → 按第 9 节验收。
3. 让 AI 干活时，把这一镜喂给它：**分镜表对应行 + 角色锁 + 场景锁 + 画风锁 + 负面词库**，让它只输出「首帧提示词」和「视频运动提示词」两段。

---

## 1. 先搞懂：「AI 感」到底从哪来

| AI 感来源 | 典型表现 | 本项目的对策 |
|---|---|---|
| 塑料皮肤 | 磨皮、五官完美对称、脸在发光 | 保留皮肤纹理和阴影；少正脸大特写；多用中景、侧脸、背影 |
| 假画质 | 过度锐化、HDR、高饱和、青橙色调 | 低对比胶片曲线、低饱和冷灰蓝、红为唯一暖色、颗粒 + 轻微光晕 |
| 无源打光 | 脸上没有阴影、全身轮廓光、蓝橙双色光 | 每个镜头写清「光源 + 方向 + 软硬 + 阴影」 |
| 奶油虚化 | 大光圈人像、背景糊成一片 | 中景 f/2.8–4，背景要「可辨认地柔」，不是糊 |
| 超广角大史诗 | 24mm 贴脸、夸张透视、CG 感 | 35mm 主力；24/28mm 只给大远景和开场收尾 |
| 漂浮运镜 | 环绕、旋转、快速变焦、镜头光斑 | 一镜一个运动，慢而重，24fps |
| 人物崩坏 | 正面说话口型乱、手指畸形、写字翻书 | 不拍正面开口说话；复杂手部动作换剪影/物件/远景 |
| 文字乱码 | 匾额、书页、告示上的字全是鬼画符 | 生成画面里不出现任何文字，大字/字幕全部后期加 |
| 颜色每镜飘 | 同一场戏一镜冷一镜暖 | 统一 LUT + 逐镜一级校正 |
| 画面太干净 | 没有人气、没有空气、没有磨损 | 雪、烟、哈气、尘、风、脚印、烛泪、旧木头 |
| 完美对称构图 | 人物永远居中、英雄站姿 | 主体偏置、前景遮挡、留白、不完美构图 |
| 声音空洞 | 干声 + 贴片音乐，没有环境 | 环境底噪 + 动作音效 + 配乐三层 |

---

## 2. 核心流水线：不要「纯文生视频」抽卡

```
脚本定稿 → 配音定稿（拿到真实音频与时长）
  → 分镜表（时间码来自音频）
  → ① 角色锁 / 场景锁（文字版定妆卡）
  → ② 文生图出首帧（每镜 2–4 张，按检查表选 1 张，必要时局部重绘）
  → ③ 图生视频（首帧图 + 运动提示词，5s 或 10s，每镜 2–3 条抽卡）
  → ④ 统一后期（LUT、颗粒、halation、24fps、字幕大字、音效混音）
  → ⑤ 验收
```

**为什么：**
- 纯文生视频：构图失控、脸每镜不一样、服装漂移、最容易出「CG 感」。
- 首帧可控：先用文生图把这一镜做成「一张合格的电影剧照」，选到满意的那一张，再让它动起来。首帧好看，成片就成了一半。
- **纯文生视频只留给空镜、氛围、转场**：雪落宫檐、烛火将尽、云压城头、旗子猎猎、雨打石阶、书页被风翻动——不带人物近脸、不带复杂动作。照样套画风锁和负面词。
- 所有带人物的镜头（第 1 镜定版照片除外）：**文生图首帧 → 图生视频**。

## 3. 焦段系统（全画幅等效）

| 焦段 | 观感 | 用在哪 | 推荐光圈 | 景深 / 焦点 | 占全片 | 提示词写法 |
|---|---|---|---|---|---|---|
| 24–28mm | 广、纵深强、人物显小、有压迫与史诗感 | 大远景、宫殿全貌、战场、开场/收尾建立镜 | f/5.6–f/8 | 大景深：前景到背景清晰，远景冷雾/空气处轻微柔化；焦点在主体或中景 | 约 15% | `24mm wide-angle lens, f/8, extreme wide shot, deep focus, foreground to background sharp` |
| **35mm（主力）** | **自然、纪实、有在场感，人与环境同时在场，不变形** | **中景、全景、横移跟拍、环境人像、大部分叙事镜** | **f/2.8–f/4** | 中等景深：主体锐利，背景可辨认但柔化，前景略虚；焦点在面部/上半身 | **50–60%** | `35mm prime lens, f/2.8, medium shot, eye-level, moderate depth of field, background readable but soft` |
| 50mm | 标准、克制、观察感 | 近景、半身、人物关系、朝堂对峙 | f/2.8–f/4 | 中等偏浅：焦点在面部/眼神，背景柔化仍可辨认 | 15–20% | `50mm lens, f/2.8, medium close-up, focus on the eyes, softly blurred background` |
| 85–105mm | 空间压缩、背景虚化、情绪聚焦 | 特写：眼神、手、奏折朱批、印章、烛火、物件 | f/2–f/2.8 | 浅景深：焦点只在眼神/手/物件关键处，背景虚化 | 约 10% | `85mm short telephoto lens, f/2.0, close-up, shallow depth of field, focus on the eyes, compressed background` |

### 3.1 为什么主力必须是 35mm
- **视野约 54°（水平），接近人眼注意范围**：人物和所处环境同时在场，像「有个人拿着摄影机站在那儿拍」，而不是舞台打光 + 85mm 奶油人像，也不是超广角堆出来的「大史诗 CG 感」。
- **透视自然**：不把脸拉宽变形，也不把背景压扁成一块糊。
- **f/2.8–f/4 景深适中**：背景还看得见，只是柔——有空间、有信息量，才像真实片场；f/1.2–f/1.8 那种「人像模式」是 AI 味和网红味重灾区。
- **轻微的不完美**：边角略软、前景有遮挡、构图略偏，比「完美居中 + 完美皮肤」更像电影。

### 3.2 三条使用注意
1. **「35mm lens」是焦段，「35mm film」是胶片格式**，别混写：焦段写 `35mm prime lens`，胶片质感写 `35mm film grain`。只写 `shot on 35mm`，模型只会给你加颗粒，透视还是它自己瞎编的。
2. **多数模型不能精确执行焦段数字**，要用「景别 + 机位 + 透视 + 景深」一起锁：`eye-level medium shot, natural perspective, subject occupies about one third of the frame, environment clearly readable, moderate depth of field f/2.8`。
3. **35mm 不是每镜都用**：大远景用 24/28，特写用 85/105；35mm 占全片 50–60%（允许 45–65%）就够了。一镜只服务一个目的。

### 3.3 光圈与景深按景别（不是越大越好、不是越虚越好）
| 景别 | 光圈 | 景深 | 焦点写在哪 | 效果 |
|---|---|---|---|---|
| 大远景 / 远景 | f/5.6–f/8 | 大景深 | 主体或中景 | 环境细节清楚、真实，不「糖水」；远景冷雾处可轻微柔化 |
| 全景 | f/5.6–f/8 | 大景深 | 人物全身 | 人物全身与环境都锐利 |
| 中景 | f/2.8–f/4 | 中等景深 | 面部 / 上半身 | 背景可辨认地柔化，有空间有信息量 |
| 近景 | f/2.8–f/4 | 中等偏浅 | 眼睛 | 背景柔化但仍可辨认 |
| 特写 | f/2–f/2.8 | 浅景深 | 眼神 / 手 / 物件关键处 | 只有背景虚化，不是「奶油糊」 |
| 禁用 | f/1.2–f/1.4 人像虚化、超广贴脸、镜头光斑、鱼眼 | — | — | — |

### 3.4 景深怎么写（分镜表硬字段）
每镜的 `景深（焦点与虚化）` 列必须写三件事：**程度 + 焦点在哪 + 前景/背景虚化范围**；一镜只有一个焦平面。模板：
```
<大/中等/浅>景深（<焦段>mm，<光圈>）：焦点在<具体位置>；前景<物件> <清晰/略虚/虚化>；背景<环境> <清晰可辨/可辨认但柔化/明显虚化>；景深覆盖<范围>。
```
例：
- 大远景：`大景深（24mm，f/8）：焦点在宫门前的孤影与前景石阶；前景覆雪栏杆与脚印清晰；背景层层宫墙与屋顶清晰可辨，远处冷雾处轻微柔化；景深从前景栏杆覆盖到背景宫墙。`
- 中景：`中等景深（35mm，f/2.8）：焦点在朱元璋面部与按案的手；前景倾倒的铜烛台略虚；背景雕花屏风与窗棂可辨认但柔化；景深覆盖人物上半身与书案。`
- 特写：`浅景深（85mm，f/2.0）：焦点在朱红大印边缘；前景烛火虚化；背景纯黑；景深只覆盖印章边缘与纸面一角。`
**禁止**：只写「浅景深 / 大光圈虚化 / 背景虚化」；不写焦点；一镜两个焦点；f/1.2–f/1.4 奶油虚化。

---

## 4. 电影滤镜：全系列统一调色「冷灰纪事」

### 4.1 定版调色（每集同一套）
| 项 | 定版参数 |
|---|---|
| 底色 | 冷灰蓝，低饱和（整体饱和度 −15% ~ −25%） |
| 阴影 | 冷灰蓝，黑位微抬（lifted blacks，不死黑） |
| 高光 | 柔和滚降（soft highlight roll-off），雪、纸、云不过曝 |
| 肤色 | 自然、略暖、保留纹理（不跟背景一起冷掉） |
| 唯一跳色 | 朱红 / 暗红（红袍、宫墙、印章、灯笼），占画面 ≤15% |
| 质感 | 细颗粒、轻微 halation（高光边缘暖红光晕）、轻微暗角（−0.3 ~ −0.5）、低对比胶片曲线 |
| 帧率/快门 | 24fps + 180° 快门（1/48s）+ 自然运动模糊 |
| 胶片参考 | Kodak Vision3 250D（日景外景）、500T（夜景/室内烛火）+ Kodak 2383 印片 LUT |
| 机身/镜头参考 | ARRI Alexa 35 + Cooke S4 或 Zeiss Supreme 定焦 |
| 影调参考 | 《绣春刀》冷灰红黑、《大明王朝1566》沉稳写实、《刺客聂隐娘》自然光、《权力的游戏》北境阴冷 |
| 色值参考 | 冷灰蓝 `#3A4148`｜朱红 `#9E2B25`｜烛光暖 `#D9A15B`｜雪纸白 `#E8E4DA` |

### 4.2 画风锁（每条提示词原样粘贴，只替换 `{lens}` `{aperture}`）
**English STYLE LOCK：**
```
Live-action historical drama film still, 16:9, shot on ARRI Alexa 35 with a {lens} prime lens at {aperture}, natural perspective, 24fps, 180-degree shutter, natural motion blur, Kodak Vision3 250D film emulation, Kodak 2383 print LUT, cold desaturated grey-blue palette, muted colors, lifted blacks, soft highlight roll-off, at most one warm accent (crimson red or candlelight), natural slightly warm skin with visible texture, fine 35mm film grain, subtle halation, gentle vignette, low contrast, no HDR, no digital sharpening.
```
**中文版（国内模型用）：**
```
真人历史电影剧照，16:9，ARRI Alexa 35 拍摄，{lens} 定焦镜头，光圈 {aperture}，自然透视，24帧，180度快门，自然运动模糊，柯达 Vision3 250D 胶片质感，柯达 2383 印片 LUT，冷灰蓝低饱和色调，黑位微抬，高光柔和，最多一处暖色点缀（朱红或烛光），肤色自然略暖有皮肤纹理，细胶片颗粒，轻微高光光晕，轻微暗角，低对比，不要HDR，不要数码锐化。
```

### 4.3 场景变体（只动光线，不动调色）
| 场景 | 光线 | 色调倾向 |
|---|---|---|
| 雪景 / 阴天外景 | 阴天漫射雪光，无直射光 | 冷灰偏青，朱红唯一暖色 |
| 朝堂 / 御书房 | 窗棂侧光 + 烛火 | 冷暗背景里一点暖烛 |
| 战场 | 铅灰天光 + 尘雾 | 低饱和土褐、铁灰 |
| 市井 | 阴天或黄昏斜光 | 低饱和土黄 |
| 夜 / 牢房 | 单光源（油灯、火把、天窗月光） | 大面积深阴影 |
| 少年 / 回忆 | 略高调、泛白 | 饱和度更低，不要「梦幻滤镜」 |

### 4.4 后期落地（剪映 / 达芬奇都行）
1. 工程统一 **24fps**。
2. 所有片段套**同一个**胶片 LUT（2383 或自建节点：降饱和 → 阴影冷灰蓝 → 抬黑位 → 柔高光 → 颗粒 15–25 → halation → 暗角）。
3. **逐镜一级校正**：白平衡、曝光——AI 每镜色温都会飘，不校就一镜一冷一暖。
4. 颗粒用一个统一强度，不要每镜不同。
5. 输出 1080p、24fps、H.264、12–20 Mbps。
6. 禁用：一键「电影滤镜」的浓青橙、HDR 锐化、磨皮美颜、60 帧丝滑、强镜头光晕。

---

## 5. 光线与空气感：让画面「有来源、有生活痕迹」
- **只用有来源的光**：阴天雪光、窗棂侧光、烛火、油灯、宫灯、火把、破晓/黄昏低角度侧光。
- **写清四件事**：光源 + 方向 + 软硬 + 阴影。例句：`single soft window light from camera-left, deep shadows on the right side of the face, no fill light, no rim light`。
- **禁用**：无影平光（棚拍感）、全身轮廓光、蓝橙双色打光、赛博霓虹、强逆光光晕、镜头光斑。
- **一场戏一个时辰、一种天气**；同一场景主光方向全片一致（主光始终从左，或始终从右）。
- **加空气和生活痕迹**：飘雪、哈气白雾、烛烟、香炉烟、尘埃、风吹袍角、灯笼轻晃、雨打石阶、纸张被风翻动、烛泪、磨损的木案、结霜的窗、雪地脚印。画面「脏一点、旧一点、有动静」，AI 感就少一半。
- **构图故意不完美**：主体偏置、留白、前景遮挡（门框、柱子、树枝、帘子、人群背影）；平视或略低机位；少用「英雄居中 + 绝对对称」。

---

## 6. 运动与表演：AI 最容易露馅的地方
- **帧率/快门**：24fps、180° 快门、自然运动模糊。禁用 60fps 丝滑感；升格慢动作只在关键句用一次。
- **一镜一个运动，慢而重**：`slow dolly-in`（推）、`slow dolly-out`（拉）、`slow crane-up`（升）、`slow lateral tracking`（横移）、`locked-off`（固定）；速度控制在每秒不超过画面 5%。
- **禁用**：快推、变焦（zoom）、环绕（orbit）、旋转、甩镜、航拍穿越、莫名其妙的手持晃动。
- **主体动作三原则：少、慢、有目的。** 可用动作清单：缓缓转身、抬头望雪、负手而立、放下茶盏、拂袖、摊开奏折、抬眼凝视、背影走远（只给全景/远景）。
- **禁用 / 慎用**：正面开口说话（口型必崩）、写毛笔字/翻书/点火等手部特写（手指必崩）、人群近景、奔跑打斗、骑马特写、小孩与动物。
- **人物出现优先级**：背影 → 侧脸 → 剪影 → 半身中景 → 手部剪影 → 物件（奏折、印、茶盏、刀、烛台）代替正脸特写。既避开「AI 脸」，又正合孤影肃杀的风格。
- **时长策略**：每段生成 5s（复杂动作可用 10s 档）。一个 10–15s 的旁白段落 = 1 个 5s 镜头 + 慢推/慢拉，或 2 个 5s 镜头（A/B 景别）剪在一起。
- **禁止用补帧/慢放把 5s 拉成 15s**（一眼假）。
- **同场景多镜**：优先用「首尾帧衔接」（上一镜尾帧当下一镜首帧），或同一张场景参考图 + 同一主光方向。

---

## 7. 服化道与建筑考据锁（明代）

### 7.1 身份视觉词典
| 身份 | 冠帽 / 发型 | 服装 | 配色 | 备注 |
|---|---|---|---|---|
| 皇帝·常服 | 乌纱翼善冠（折角向上） | 盘领窄袖团龙袍 | 明黄 / 赭黄 / 暗红 | 登基大典用衮冕 |
| 皇帝·老年/日常 | 翼善冠 | 暗色团龙袍，有褶皱、旧感 | 暗红、墨色 | 胡须花白，脸部消瘦有风霜 |
| 官员 | 乌纱帽 | 团领袍、补子（文禽武兽）、革带、朝靴 | 青、绿、红 | 补子洪武后期渐成定制 |
| 后妃 | 凤冠（礼服） | 大衫、霞帔；常服素雅 | 深青、大红、素色 | 马皇后要有「布衣皇后」的朴素感 |
| 儒士 / 文臣便服 | 方巾、束发 | 道袍 / 直裰，交领右衽 | 青灰、月白 | 布袜青履 |
| 百姓 / 农夫 | 头巾（网巾、幅巾） | 短褐、布衣 | 土褐、灰、靛蓝 | 草鞋，衣服有补丁和磨损 |
| 武将 / 锦衣卫 | 罩甲、铁盔 / 乌纱 | 飞鱼服、绣春刀；布面甲、腰刀 | 暗红、黑、铁灰 | 甲胄要哑光旧金属，不要塑料亮面 |
| 僧人 | 光头 | 僧袍 | 灰、褐 | 少年朱元璋 |

### 7.2 时代硬规则（写进负面词、逐镜检查）
- **男子**：束发、戴巾/冠/帽，按年龄留须。**禁止**辫子、半剃发、清宫服饰。
- **建筑**：洪武—建文朝都城在**南京**，用南京明故宫（南京明宫）；**永乐以后**才用北京紫禁城（1420 年建成）。不要给朱元璋配北京故宫雪景。
- **禁止混搭**：日本和服/武士甲/武士刀、韩服、仙侠飘逸白发、戏曲脸谱与浓妆、唐风高髻、塑料亮面盔甲、现代水泥/玻璃/电灯/霓虹。
- **文字**：匾额、招牌、书页、告示一律不出现可读文字（AI 写汉字必乱），后期再加。

### 7.3 角色锁 / 场景锁（每集写一次，全片逐字复用）
**角色锁示例（朱元璋 · 中年）：**
```
Emperor Zhu Yuanzhang, a lean weathered Chinese man in his mid-50s, angular face, high cheekbones, deep-set eyes, short greying beard, black winged yishan crown, dark crimson round-collar dragon robe with subtle gold embroidery, worn fabric, black leather belt, no makeup
```
**场景锁示例（洪武 · 南京明宫雪景）：**
```
Nanjing Ming imperial palace in the Hongwu era, vermilion walls, yellow-glazed double-eaved hip roofs, white marble balustrades, snow-covered courtyard, bare old pines, grey overcast winter sky, no plaques, no text
```
规则：每集把主角、主要场景各写成一段锁，**所有提示词原样粘贴，不改写**；AI 每次改写都会让脸和衣服漂移。
**与分镜表的对应（v3.4）**：角色锁原文 = 分镜表 `人物固定（角色锁原文，逐字粘贴）` 列；场景锁原文 = 分镜表 `场景固定（场景锁原文，逐字粘贴）` 列。全片逐字复制，不改写、不省略、不写「同上」；空镜 `人物固定` 写「无人物（空镜）」，场景锁照贴。锁定卡模板见 `video-storyboard/assets/锁定卡模板.md`。

---

## 8. 提示词系统

### 8.1 五段公式（顺序固定，一条 80–150 英文词）
```
[镜头]   景别 + 机位高度/角度 + 焦段 + 光圈 + 景深/焦点 + 运镜
[主体]   角色锁原文 + 动作/姿态 + 表情 + 朝向
[空间]   前景 / 中景主体 / 背景，三层各写一句，写清位置关系 + 空气与生活痕迹（雪/烟/哈气/尘/风/脚印/磨损）
[光与时辰] 光源 + 方向 + 软硬 + 时辰天气 + 阴影
[画风锁] STYLE LOCK 原文（{lens}{aperture} 换成这一镜的值）
```
- 景深/焦点写进英文提示词：`deep focus`（大景深）、`moderate depth of field`（中等景深）、`shallow depth of field, focus on the eyes`（浅景深）；中文版同理写「大景深 / 中等景深 / 浅景深，焦点在……」。
- 图生视频再补一段运动：`Camera: slow dolly-in. Subject: ...`（只写一个运镜 + 一个微动作）。
- **越靠前权重越高**：主体和镜头放最前，画风锁放最后。
- **用具体名词和物理描述**，不用「史诗感、震撼、高级、绝美、大片感」这类空形容词。
- **一次只改一个变量**做重试（只改光，或只改景别），否则不知道哪个起了作用。
- 英文提示词给英文模型；中文提示词（中文画风锁 + 中文负面词）给国内模型。一集尽量用同一种语言、同一个模型跑完。

### 8.2 负面词库
**English NEGATIVE（每条都带）：**
```
cartoon, anime, illustration, painting, 3D render, CGI, plastic skin, airbrushed, beauty filter, over-sharpened, HDR, oversaturated, teal and orange grade, heavy bloom, lens flare, bokeh balls, heavy vignette, watermark, subtitles, Chinese characters, garbled text, logo, modern objects, plastic, neon, Qing dynasty queue, Japanese kimono, samurai armor, Korean hanbok, fantasy armor, opera makeup, heroic symmetry, floating camera, fast zoom, orbit, whip pan, distorted hands, extra fingers, deformed face, melting face, morphing, flickering, frame warping
```
**中文简版：**
```
动漫，插画，3D渲染，CG感，塑料皮肤，磨皮，美颜，过度锐化，HDR，高饱和，青橙色调，重度光晕，镜头光斑，水印，字幕，文字乱码，现代物件，塑料感，霓虹，清朝辫子，和服，武士甲，仙侠风，戏曲脸谱，对称英雄构图，快速变焦，环绕运镜，甩镜，手指畸形，多指，人脸变形，画面闪烁
```
按镜头追加专项负面词：有纸就加 `text, writing, calligraphy`；有手就加 `extra fingers, deformed hands`；人物镜加 `talking, open mouth, lip sync, face towards camera`。

### 8.3 改写范例（旧分镜 → 可直接用的提示词）

**范例 A｜镜2：空白文书红印（物件特写 · 慢推）** — 这一镜没有人物，用 50mm 而非 35mm，说明「焦段按镜头目的选」。
- 首帧提示词（文生图）：
```
Live-action historical film still, 16:9, 50mm lens at f/2.8, close-up, camera slightly above the desk looking down at 30 degrees. A single blank sheet of aged rice paper with one large vermilion official seal at the lower corner lies on an old dark wooden desk, paper fibers and a slight curl at the edge visible. Foreground left: a guttering candle in a brass holder, flame slightly out of focus. Midground: the blank paper, the only bright surface. Background: a pitch-black room fading into shadow, a faint wisp of candle smoke. Single warm candlelight from camera-left, soft falloff, deep shadows on the right, no fill light. Cold dark surroundings, the vermilion seal as the only saturated color. Shallow depth of field, focus on the vermilion seal and the paper fibers, the candle flame slightly out of focus. Dust motes drifting in the light. [STYLE LOCK: 50mm, f/2.8] [NEGATIVE] + text, writing, calligraphy, printed words, modern pen, electric light
```
- 视频运动提示词（图生视频）：
```
Camera: very slow dolly-in toward the paper, steady and heavy. Subject: the candle flame trembles slightly, a thin thread of smoke drifts upward, the corner of the paper lifts a little in a draft. 24fps, natural motion blur, calm and ominous.
```
- 为什么这样改：有光源（烛火，左侧）、有材质（纸纤维、旧木、铜烛台）、有空气（烟、尘）、红色唯一；负面词堵住模型「往白纸上加字」的毛病。

**范例 B｜镜5：御书房朱元璋拍案（中景 · 慢推）**
- 首帧提示词（文生图）：
```
Live-action historical film still, 16:9, 35mm prime lens at f/2.8, medium shot from slightly low eye level, moderate depth of field, focus on his face and pressing hand. In a dim Ming dynasty imperial study, Emperor Zhu Yuanzhang, a lean weathered Chinese man in his mid-50s, angular face, high cheekbones, deep-set eyes, short greying beard, black winged yishan crown, dark crimson round-collar dragon robe with subtle gold embroidery, worn fabric, black leather belt, no makeup, stands behind a heavy dark wooden desk, one palm pressed hard on the desk, body leaning forward, glaring down at scattered memorials. Foreground right: an overturned brass candlestick and drifting smoke, slightly soft. Midground: the emperor in dark crimson, a flood of memorials and one blank folded document on the desk. Background: carved wooden screen with a faint dragon pattern in shadow, lattice window with cold daylight on the left, readable but softly out of focus. Cold daylight from the left lattice window, slightly hard side light, plus a little warm candlelight from the desk; harsh shadows on the right side of his face, no fill, no rim light. Thin smoke, scratched wood, worn fabric. [STYLE LOCK: 35mm, f/2.8] [NEGATIVE] + talking, open mouth, lip sync, extra fingers, text, plaque
```
- 视频运动提示词：
```
Camera: slow dolly-in, steady, heavy. Subject: his palm slams down on the desk, memorials jump and settle, the candle flame shudders, his sleeve and beard sway slightly, then he slowly raises his eyes toward camera-left. 24fps, natural motion blur, no fast movement.
```
- 为什么这样改：中景而不是大特写，手在画面里够小，不容易崩；不写「怒目圆睁」「大喊」，只写物理动作（拍案、纸跳、烛火晃、抬眼），情绪让观众自己补；正面开口说话是大忌，所以用 `glaring down` + 抬眼。

**范例 C｜镜13：雪景宫门红袍孤影（大远景 · 升镜拉远）**
- 首帧提示词（文生图）：
```
Live-action historical film still, 16:9, 24mm wide-angle lens at f/8, extreme wide shot, high angle, slow crane-up and pull-back. A lone figure in a dark crimson Ming dynasty dragon robe and black winged crown, seen from behind, stands small in the lower third of the frame at the foot of a snow-covered palace gate. Foreground: snow-laden white marble balustrade and a trail of footprints leading to the figure, light snow falling. Midground: the small red-robed figure against vast white snow. Background: tiers of vermilion walls and yellow-glazed double-eaved roofs of the Nanjing Ming imperial palace fading into cold mist, bare pines, grey overcast winter sky. Overcast diffused snow light, no direct sun, soft shadows, cold grey-blue palette with the crimson robe as the only warm accent. Deep focus, fine falling snow particles, quiet and desolate. [STYLE LOCK: 24mm, f/8] [NEGATIVE] + face visible, front view, talking, crowd, modern buildings, snowstorm
```
- 视频运动提示词：
```
Camera: slow crane-up and pull-back, heavy and steady. Subject: the lone figure stands still, robe hem and sleeves stir in the wind, snow falls continuously. 24fps, natural motion blur.
```
- 中文版首帧提示词（国内模型用）：
```
真人历史电影剧照，16:9，24mm广角镜头，光圈f/8，大远景，高机位俯拍。洪武年间南京明宫宫门前，大雪覆盖的石阶与汉白玉栏杆，一个身穿暗红团龙袍、头戴乌纱翼善冠的背影孤零零站在画面下三分之一处，人物很小。前景是覆雪栏杆和一串通向人物的脚印，空中细雪飘落；中景是茫茫白雪中的一点红袍；背景是层层朱红宫墙与黄色琉璃重檐屋顶，没入冷雾，几棵枯松，阴沉的灰色冬空。阴天漫射雪光，无直射阳光，柔和阴影，冷灰蓝色调，红袍是唯一暖色。大景深，焦点在孤影与前景石阶，远景冷雾处轻微柔化，细雪颗粒可见，肃杀孤独。柯达Vision3 250D胶片质感，细颗粒，轻微高光光晕，轻微暗角，低对比，低饱和，不要HDR，不要数码锐化。
```
- 为什么这样改：大远景用 24mm + f/8 深景深才有「宫殿的体量」；人物给背影、占画面小，脸和手指的崩坏风险直接归零；前景脚印把视线引向人物，飘雪、风吹袍角提供「活着的空气」；把「故宫」改成「南京明宫」，堵住考据硬伤。

**范例 D｜空镜（可以纯文生视频的少数情况）**
```
Live-action historical film still, 16:9, 85mm lens at f/2.8, close-up of snow gathering on the ridge of a yellow-glazed Ming palace roof, a row of small stone guardian beasts half-covered in snow, slow lateral tracking, overcast diffused daylight, cold grey-blue palette, a blurred vermilion eave in the foreground, snowfall drifting across frame, deep quiet atmosphere. [STYLE LOCK: 85mm, f/2.8] [NEGATIVE] + people, text, modern buildings
```

---

## 9. 单镜生成 SOP（每镜照做）

| 步骤 | 做什么 | 通过标准 / 产出 |
|---|---|---|
| 1 写提示词 | 从分镜表取这一行：景别/机位/焦段(mm)/光圈/景深/焦点/运镜/光线与空气/主体表演/人物固定/场景固定/画面质感；用五段公式写；再贴画风锁、专项负面词 | 一段首帧提示词 + 一段运动提示词，焦段/光圈/景深/光向与分镜表逐项一致 |
| 2 出首帧 | 文生图，16:9，每镜出 2–4 张 | 候选图编号 `ep01_s02_kf_v1..v4` |
| 3 首帧验收 | 对照下面的首帧检查表，选 1 张；小问题局部重绘，大问题重出 | 一张合格的「电影剧照」 |
| 4 图生视频 | 首帧图 + 运动提示词，5s（或 10s 档），运镜控制调「慢/低」，每镜 2–3 条 | 候选片段 `ep01_s02_clip_v1..v3` |
| 5 片段验收 | 对照片段检查表；不合格按重试顺序处理 | 一条定版片段 |
| 6 归档记录 | 记下模型、档位、种子、提示词版本、入/出点；实际焦段观感/景深与分镜表不符时回改分镜表备注 | 写回分镜表「模型/档位/种子」与「状态」列（待生成 → 首帧已选 → 片段已选 → 已调色 → 已验收） |

**首帧检查表（10 条）：** ① 景别、焦段观感、景深/焦点、机位对得上分镜表；② 脸、手指、服饰、冠帽没错；③ 无文字乱码、无水印；④ 无现代物件、无和风/清宫/仙侠混搭；⑤ 光源有方向、有阴影；⑥ 没有塑料皮肤和 HDR 味；⑦ 主体位置留出运动空间和后期大字位；⑧ 颜色落在「冷灰 + 一点红/烛光」里；⑨ 姿态和眼神有情绪；⑩ 单看这一帧像电影截图。

**片段检查表（9 条）：** ① 脸不崩、不闪、不变形；② 手和道具不出戏；③ 动作少而慢、自然；④ 运镜只有一个且慢；⑤ 无突然融化、跳帧、多出人物；⑥ 背景稳定不抖；⑦ 时长够剪（≥5s）；⑧ 与前后镜光线方向、服装、时辰一致；⑨ 没有变成「动画片」。

**重试顺序（别上来就全改）：**
`改运动提示词 → 换首帧（同一提示词重出/局部重绘）→ 换模型或换 5s/10s 档 → 简化分镜`
**连续 3 次同一个问题修不好 → 不是提示词的问题，是镜头设计的问题**：换背影、换景别、换物件、拆成两镜。

**抽卡预算参考：** 普通镜 首帧 2 张 + 视频 2 条；重点镜（钩子、关键句、收尾）首帧 4 张 + 视频 3 条。不要无限抽。

**分镜表回填：** 每选定一条首帧/片段，回填「模型/档位/种子」并推进「状态」；首帧检查表第 ① 条与分镜表的焦段/景深对不上时，先改分镜表再重出，不带着矛盾往下做。

---

## 10. 声音：另一半真实感

### 10.1 配音（定版）
- 参数：`voice=avocado_v2:vd_c8_zh_cn_615dc010f130`，`language=zh`，`speed=100`；纯中文母语、深沉平静沧桑，平静开讲、越讲越激动。旧沙哑声已废弃。
- **分段生成**（按章节或自然段），保留气口，后期拼接；语速和情绪靠标点与句子长短控制，不靠调 `speed`。
- **TTS 友好写法**：数字、年份写汉字（「洪武十八年」而不是「1382年」）；避免括号、斜杠、英文缩写；长句拆成 ≤20–25 字的短句。
- **多音字试听表**：朱棣（dì）、李善长（cháng）、胡惟庸（yōng）、海瑞（ruì）、戚继光（qī）、崇祯（zhēn）、袁崇焕（huàn）、常遇春（cháng）。读错就整句改写换同音字，或单独重生成这一句。
- 导出 WAV 给剪辑，另存一份 MP3 备份。

### 10.2 环境音三层（每场戏都要有）
| 层 | 内容示例 | 音量参考 |
|---|---|---|
| 环境底噪 bed | 雪天风声、宫殿空旷回声、市井远人声、战场风与旗声、牢房滴水 | −24 ~ −18 dB |
| 动作音效 foley | 衣料摩擦、脚步、纸张翻动、杯盏、烛火噼啪、印章落纸、刀鞘碰撞 | −18 ~ −12 dB |
| 点睛 accent | 大鼓、钟、刀出鞘、折扇合拢 | 只在转折和大字出现时 |

### 10.3 配乐与混音
- 配乐：磅礴大气中式史诗——低沉大鼓、弦乐、古筝、编钟；**压在旁白之下**，旁白段做 ducking（压低 8–10 dB）。
- 钩子前 0–3 秒可先入低频鼓点或弦乐；收尾拉镜处抬起，片尾留 1.5–2 秒余韵。
- 混音目标：旁白为主（−6 dB 左右），环境 −24 ~ −18，音乐 −20 ~ −16；整体响度约 **−14 LUFS**，峰值 **−1 dBTP**；旁白只做轻压缩、去齿音，不加夸张混响。
- 字幕：自动识别后逐字校对（人名、官职、年号、数字），错一个字都会被评论区抓。
- 声音自检：闭眼听——像不像「一个人在讲，周围有环境」？有没有哪一段只剩干声？音乐有没有盖过人声？转场处有没有声音断层？

---

## 11. 去 AI 感 20 条终检（成片逐条打勾）

**画面**
1. 本镜焦段(mm)、景别、景深/焦点、运镜与分镜表一致；全片 35mm 占 50–60%
2. 大远景/全景景深够深（f/5.6–8，deep focus），焦点清楚，不是全片背景糊成一片
3. 中景/特写是「背景略虚」而不是「奶油虚化」；没有 f/1.2–1.4 人像虚化
4. 光源有明确方向和来源，脸上有阴影过渡，不是无影平光
5. 没有轮廓光、蓝橙双色光、镜头光斑、霓虹
6. 低饱和冷灰蓝，红/烛光是唯一跳色，没有高饱和和 HDR 味
7. 皮肤有纹理、胡须头发有细节，没有磨皮塑料感
8. 服装、冠帽、建筑符合明制与人物所在年代（洪武不用北京故宫）
9. 画面里没有任何文字、匾额、水印、现代物件
10. 人物不是正面开口说话；优先背影、侧脸、剪影、手部、物件
11. 动作少、慢、有目的；没有复杂手部动作、人群近景、打斗
12. 画面有空气和生活痕迹：雪、烟、哈气、尘、风、脚印、磨损
13. 构图不完美对称：有前景遮挡、留白或主体偏置

**声音**
14. 旁白是定版音色、speed=100，平静开讲、越讲越激动
15. 多音字、数字、年份读对
16. 每个场景都有环境底噪（雪风、宫殿回声、市井、战场）
17. 有动作音效；配乐压在人声下，钩子和结尾抬起

**后期**
18. 所有片段同一 LUT，逐镜校过色温与曝光
19. 有细颗粒、轻微光晕、暗角，24fps，没有 60 帧丝滑感
20. 字幕无错字；响度约 −14 LUFS；无黑帧、卡帧、跳帧

---

## 12. 模型使用通用备注
- 主流视频模型基本都支持图生视频；优先选支持 **首帧+尾帧、角色参考、运镜控制、负面词、固定种子** 的版本。
- 运镜能用模型自带的「镜头控制」就用（推/拉/摇/移，幅度调低），文字描述只做补充。
- 10s 档只给需要完整动作的镜，其余用 5s；首尾帧衔接优先用于同场景连续镜头。
- 1080p 直出即可；不要重度超分、不要补帧拉时长（塑料感的主要来源）。
- 换模型 = 换画风：一集尽量用同一个模型、同一个版本跑完。
- 本手册的英文提示词可直接用于英文模型；国内模型用中文画风锁 + 中文负面词，逻辑完全相同。

---

*本手册与 `references/workflow.md`、`references/case-ep01.md` 配套。改定版参数时，只改第 3、4 节和正表的「定版参数表」，不要另起一行追加。*
