# 王國邊境 V24.4 · 月門之誓

## 兩族手繪部隊

新增 20 張帶透明通道的 WebP 圖集，沿用 V24.3 銀甲盾衛的俯視角度、材質和光源。以專案原創盾衛圖稿為參考生成各組姿勢，編碼為 `dist/art/unit_*.webp`。每張 5 欄、6 列，欄位依序為南、東南、東、東北、北。西側三方向由鏡射取得。原有盾衛的定位仍由 `dist/heraldry.js` 管理。

- 一般部隊每列依序為待命、兩個步態、蓄力、出手、倒下。飛行單位以滑翔和拍翼替代步態。
- `porters` 與 `laborers` 另含兩個扛木步態、兩個運金步態，以及施工時舉槌和敲擊。
- `engines`、`fleet`、`haulers` 各由兩族共用，上三列是王國、下三列是赤牙。按原本的攻擊、裝載與摧毀事件切換狀態。

執行 `node studio/company.mjs` 可由已提交的 WebP 重新測量並產生座標表 `dist/companyFrames.js`。框線接近披風、武器的列會列出檢視提示。遊戲在 `dist/company.js` 依軀幹重心及腳底、船底或飛行中心定位。戰鬥時從原本的出手影格 15 播放攻擊，傷害與冷卻由模擬決定。使用 `node test244.mjs` 驗證所有 600 格與 22 種造型。

## 月門的鏡頭與光源

灰石谷北橋由一對守門像和狼首橋墩標記。主選單與這一段河谷使用為本專案生成的原創靜態插畫。霧、水花、火星與角色動態由遊戲繪製。固定俯角為 48 度，角色預覽可調整俯仰。角色的接觸影、投影、光源位置、遮罩、草葉與選取圈都依腳底座標定位。

studio/sentinel/forge.py 重新使用原有骨架和 24 組關鍵姿勢，重做兩軍輪廓、頭盔、肩甲、巨魔的面部與戰鎚。Babylon.js 負責節點、相機和關節姿勢插值，透過 WebAssembly 的深度緩衝、光源深度圖、金屬高光與四取樣抗鋸齒繪製人物。PixiJS 和 Canvas 處理地形、建築、海空、攻城器械、特效、迷霧與戰場組合。

動作快取由相同模型生成，共 12 × 24 × 8 個畫格，腳底座標與即時模式相同。完整畫質會優先複用相同姿勢，單幀新繪角色累計超過 5.8 毫秒後改用最近的快取姿勢。效能模式、遠景及無法使用 WebAssembly 或 gzip 解壓縮的環境也會走快取。未提供全 3D 地形或可旋轉的實戰鏡頭。F2 可切換 v1.3。

## v1.3 鐵誓渡口

## 暗黑寫實微縮戰場

本版以同一組 48 度正交角度呈現地面與十二個關節模型。兩族工人、步兵、弓手、騎士、祭司、突襲者、矛手、獨眼巨魔、薩滿及兩族英雄共用同一套光照與尺寸規範。升級兵種沿用基礎模型。投石車、海空軍與建築底圖沿用既有繪圖。遊戲採固定視角的 2.5D，鏡頭可以移動、縮放。

- studio/foundry/forge.py 生成可編輯的 Blender 場景和 24 組關節姿勢。時間軸第 1 格待命，第 2–9 格行進，第 10–15 格蓄力，第 16–20 格出擊，第 21 格受擊，第 22–24 格呼吸。
- bake.cpp 為每個模型輸出 8 個方向，使用逐姿勢的光源深度圖、表面法線、遮蔽、冷色天空光和暖色主光。shadows.cpp 用相同方向投影模型到地表。pack.cjs 與 shadows.cjs 產生 2,304 個動作畫格、定位資料與配套陰影。投影中心固定在模型腳底。
- dist/diorama.js 依單位和光源在地圖上的距離與相對方向套用火光。單位遮罩限制照明範圍，植被使用地圖座標，經過時會遮住一小部分鞋底。地形、建築明暗和道路材質為快取繪製。灰石谷北橋的石面、水流與岸邊以原創生成圖重繪，其他區域以舊地圖為基礎重新調光和鋪材質。
- dist/foundry.js 管理 PixiJS 場景、共用貼圖與 Ticker。模擬、點選和視野邏輯不依賴換裝狀態。F2 對照同一戰局的 v1.2 斜俯視。其餘舊版由選單選取。

# 歷史版本 1.2 · 高嶺戰歌

## 2.5D 斜俯視

使用固定 48 度正交鏡頭、分層地形和預先繪製的多姿勢角色。對地圖而言，一格在原倍率下的橫向長度為 32 像素，縱向長度約 23.8 像素。角色與房屋以地面接觸點定位，保留獨立高度。鏡頭轉換會重新計算可視矩形與游標反投影。V 鍵的格線仍顯示正方格。

陰影取自角色朝向、步態及出招狀態的簡化關節位置和建築高度。繪製順序以地面深度排列，飛行單位置頂。屋頂遮住選中部隊時會淡化。戰爭迷霧在場景完成照明後再合成。灰石谷北橋使用單獨繪製的石橋、岸線與草地，對齊原始地形。背景貼圖的投影不改動尋路格或船隻航道。

- ridge、ridgeHero、ridgeAid 分別為四列六姿勢的原創陸軍圖集。水平鏡射和相鄰方向共用部分姿勢。ridgeSky 與 ridgeSea 提供飛行、投石車及艦艇造型。
- D 原版使用 musterD、nobles、aides，在 F2 切換時保留地圖、時間、選取和部隊命令。角色以繪製好的姿勢切換，鏡頭角度固定，無法自由旋轉。精銳與基礎兵種共用部分動作，以尺寸、頭像與金色標記區分。
- walls、works 是兩族主堡、軍事建築、資源設施及兩種金礦。groves 包含林木、旗幟及遺跡。faces 有 16 個肖像。pass 是北橋地表，highland 為標題主視覺。
- 本版新增圖像為本專案生成的原創美術。發行包包含編譯完成的 WebP 和圖塊座標。studio/highland.cjs 是選用的素材匯入工具，需要另備原始 PNG 或同版面新素材。執行遊戲、重建離線版或輸出比較圖都不需要原始 PNG。

## v1.1 與先前版本的素材

本版以原創奇幻美術製作星鐵王國及赤牙氏族的圖集。citadel.webp 與 ironfang.webp 各 16 格，含三階城堡、各類設施、施工與廢墟。quarry.webp 提供不同存量的金礦、廢礦、樹樁與海上設施。sigils.webp 為 6 × 6 圖示，包含兩族頭像、命令與技能。由 atlas.js 指定各區邊界，field.js 和 animation.js 決定建築寬度與兵種高度，scale.js 直接用相同繪圖函式顯示比例。

三張大型戰場底圖各為 3744 × 2448 像素，以 36 像素為取樣格，顯示時換算成邏輯格 32 像素。實體碰撞使用地圖格與單位半徑，屋頂與旗幟允許超出地基。

海港圖集 dist/art/harbor.webp 為原創透明像素風插圖。九個區域涵蓋兩族鑽井臺、煉油廠、運油船、海上油田、油桶與龍骨研究圖示。兵種動畫與圖鑑共用同一套陣營與科技資料。

v1.1 像素角色使用 dist/art/march.webp。studio/muster.cjs 以自製幾何模型、正交相機、深度緩衝及光照離線繪製雙族共 22 組造型，每組 8 方位 × 8 格姿態。包含站立、四個步態、起手、擊中與收勢。船帆與翅膀也會隨時間變化。各格為 96 × 96 像素。

開發機有 Node.js 和 @napi-rs/canvas 時，可在專案根目錄執行 `node studio/muster.cjs` 重新生成角色圖集及 ranks.js。用 `node studio/release.cjs blacktide.png` 可重現第三章的無介面戰場畫面。遊戲執行本身不需要這些開發工具。

## 0.8 · 聚落建築

以 1990 年代俯視奇幻戰略遊戲讀圖方式為參照。採原創輪廓、外牆構造與標記。兩族透過建材、屋頂形狀、入口、輪廓及功能建物區隔。將早期主堡的量體收小，避免一開始就與高階城堡具有相同的塔樓密度。以 32 px 邏輯格測試，在地面尺度優先辨識門、外牆及屋頂。建築圖鑑、施工預覽、戰場與建築頭像共用 dist/atlas.js 內的 structureArt。建築外觀寬度定義於 dist/field.js，與遊戲碰撞格分開。

兩張透明 WebP 圖集均使用新生成的原創像素風插畫。圖集共 32 格，手動檢查取樣框，以免將鄰格附件帶入。每族 13 張建築圖含主堡三階，其餘 6 格呈現施工、資源與摧毀後的環境。

|圖集|索引|素材|
|---|---|---|
|keeps|0–7|星鐵王國的主堡三階、兵營、農舍、塔、伐木場、鐵匠鋪|
|keeps|8–15|赤牙氏族對應建物|
|trades|0–4 與 8–12|兩族的重裝、機械、法術、空軍與水軍設施|
|trades|5–7|金礦、施工架、枯竭礦坑|
|trades|13–15|兩族的倒塌遺跡及樹樁|

使用已安裝 @napi-rs/canvas 的 Node 環境，在原始碼根目錄執行 `node studio/gallery.cjs ../Kingdom-Frontier-Keeps-v0.8.png` 即可從發行圖集重新輸出比較表。

## 王國邊境 0.5 · 美術規格

延用 0.4 版美術和本專案 Unity 0.3 的同源原創圖集。發行時使用 13 個 WebP，座標以 dist/data.js 及 dist/atlas.js 為準。dusk 是開場全幅插畫，描繪夕陽下的灰石谷，畫面兩側由藍甲人類統帥與獨眼獸人對峙，標題與操作元件由 HTML 呈現。valley 為預先烘焙的 2496 × 1632 地形。town、clans、portraits 提供各族升階建築、部隊與頭像。fleet、renown 收錄英雄、飛行單位、船艦及法術。其餘沿用 land、ui、units、rear、props 及石紋 stone。以下保留早期版的原始美術筆記供參考。

## 0.4 美術筆記

美術在內建 ImageGen 生成。來源為本專案的文字描述，背面動作再參照同批的 units 圖。部署用檔案為 dist/art/ 的 WebP，另有程式產生的 stone.webp 雜訊紋理。前景圖集保留原始尺寸與透明度，地表與指令面板縮為 920 × 920。圖塊座標在 dist/atlas.js，替換時需一併檢查正面、背面、左右翻轉與動作接點。

## dist/art/land.webp

Produce an actual game developer's TRANSPARENT SPRITE ATLAS, square 1:1. Exactly 16 individual cutout sprites, perfectly aligned 4 columns by 4 rows of equal SQUARE invisible cells. Each isolated asset is fully visible, centered in its cell, scaled to fill 85% with clear transparent gutters, never touching other cells. No text, numbers, frames, backdrops or ground platforms. Beautiful ORIGINAL fantasy medieval RTS computer game art. Rich painterly late 90s deluxe high resolution pixel-art sprites, beautifully shaded clustered pixel brushwork, jewel-like deep saturated colors, high local contrast and dark outlined silhouettes, convincing tactile details at small scale. Same fixed high angle three quarter overhead view (camera from south looking north down at 52 degrees, entrances towards bottom edge, square footprints parallel to image, no diamond isometric bases). Strong warm sunlight from top left with cool shadows. First row, left to right: 1 grand compact pale stone royal human keep with clustered tall vivid cobalt BLUE conical roofs, gold finials and waving blue pennants, golden central gate, 2 broad medieval timber military barracks longhouse BLUE tiled roof and round gold crest, 3 rustic thatched farmhouse with a tiny fenced golden wheat patch attached to the side and blue cloth, 4 narrow tall stone watchtower with a single BLUE conical roof. Second row: 1 enormous spiky dark basalt and iron red-clan stronghold with large deep scarlet roofs and red pennants, 2 scarlet hide-roof timber raiders' barracks lodge with tusks, 3 red thatched nomad hut with fenced crops, 4 tall red-canopy spiked wood watchtower. Third row: 1 timber smithy with blue shingle roof and stone chimney with fiery orange forge, 2 rocky gold mine with a dark timbered opening and bright gold nuggets and a tiny minecart, 3 a little craggy formation of gray boulders with green moss, 4 unfinished square building scaffolding of wood pillars and rubble. Fourth row: 1 full lush deciduous dark emerald oak with lobed detailed crown, 2 lighter jade broadleaf maple with scalloped dense leafy crown, 3 tall forest green fir pine tree, 4 single beautiful dark green spruce tree. All foliage is green, no background, clean alpha. No people. Make it look like a labor of love, high-end game art.

## dist/art/units.webp

Create a transparent sprite atlas for a professional original fantasy 2D real time strategy computer game, evenly spaced REGULAR GRID of EXACTLY SIX horizontal rows and FOUR vertical columns on a portrait canvas 2:3. 24 sprites, one centered in each invisible square cell, transparent gutters. Completely isolate every single sprite, no overlap, no words, no labels or grid lines, no backdrop. Appealing highly detailed 1990s hand painted pixel game sprite art, crisp clusters of pixels and deep outlines, bright highlights, vibrant royal blue heraldry, warm skin values, readable at 50px, chunky solid proportions and large heads. Viewing angle is always high overhead 3/4 above, view of top and front sides seen from high up. Every sprite displays a full body including both feet, facing slightly down and to the RIGHT. EACH ROW is a separate unit type. FOUR COLUMNS are FOUR DIFFERENT FRAMES of that same unit performing different actions. column 1 ready stance, column 2 stepping forward right leg, column 3 stride left leg, column 4 action pose in full motion. Keep each row same character and identical outfit. Row 1: stout human lumberjack peasant with golden hair and beard, cobalt BLUE vest over cream shirt and brown boots, carrying a little wood axe, fourth pose chopping down. Row 2: human royal armored foot soldier in bright polished plate and steel kettle helm with vivid royal BLUE feather and blue kite shield with gold rim, fourth pose leaning forward and slashing. Row 3: human longbow ranger wearing a vivid cobalt BLUE hooded cloak and brown leather, fourth pose drawing bow right. Row 4: bulky muscular green orc with small lower tusks, red shoulder plates and red leather vest, grey cleaver, fourth pose lunging. Row 5: armored blue knight on brown horse with royal BLUE caparison, fourth pose rearing. Row 6: compact wooden fantasy catapult on wheels with steel rims and bold blue cloth banners, fourth pose arm up. All must be original non-branded generic designs, transparent background. Consistent size within each row. No floor shadows.

## dist/art/ui.webp

SQUARE EDGE TO EDGE 4 by 4 mosaic of exactly SIXTEEN fantasy computer game icons for original medieval RTS game. Each cell must be perfectly square occupying 25% of image width and height. NO borders, NO gutter, NO frames, NO letters, no text, no numbers. Old school bold hand-painted 90s PC game oil art icons, strong contrast warm golden light against cool very dark indigo textured shadow backgrounds; iconic saturated primary colors, high-end fantasy illustration, heroic slightly rugged realistic expressions, crisp and easy to read at tiny sizes. EACH ICON FULL-BLEED. Top row: four different expressive fantasy human unit PORTRAITS, tightly cropped faces filling square, looking to the right: 1 handsome blond lumberjack with short golden beard, thick eyebrows and bright blue tunic, 2 stern blue-feathered polished steel helmet foot soldier with mustache, 3 young female ranger with a royal blue hood and a bow, 4 fierce bronze knight with winged closed visor and bright blue plume. Row 2: 1 green orc raider PORTRAIT with heavy brows and small tusks, 2 a wooden fantasy catapult on wheels with blue pennant, 3 close-up of a shining blue steel shield with gold lion emblem, 4 a blue and gold medieval king's crown. Row 3: four iconic objects on very dark ground, 1 golden leather boot stepping right with green motion streaks, 2 crossed silver swords lit by fiery glow, 3 raised open palm of armored steel glove facing viewer stop gesture, 4 gold nuggets and iron pickaxe. Row 4: 1 timber mallet raised with sparks over wood planks, 2 wooden cart piled with lumber and gold coins, 3 hourglass glowing with gold sand, 4 waving scarlet war banner on gold spear. NO captions of any kind. The composition is a single flat sheet of 16 different illustrations, each in its own equal quadrant of the grid.

## dist/art/grass.webp

Create one SEAMLESS tileable terrain TEXTURE for the grass ground of a real-time strategy computer game. Perfect square, entire image is ground looking STRAIGHT down at a sunlit medieval meadow from 40 feet overhead, orthographic. Evocative professionally hand-painted highly detailed lush irregular green grassy ground cover for a classic late-90s richly colored fantasy strategy game, little quiet clusters of tiny grass blades, lots of fine textured details, broken up by very subtle softly mottled yellow green patches and dark green grasses, tiny dirt flecks. Dominant color fresh midtone mossy meadow GREEN, soft warm highlights, darker deep green ambient occlusion in low clumps. Vary scale in organic patches. Playable soft subtle restrained contrast. Absolutely NO trees, large plants, no paths, no flowers, no rocks, no horizon, no props, no buildings, no grid, no characters, no UI, no typography. Uniform lighting edge to edge, square top down seamless texture.

## dist/art/rear.webp

Use this exact sprite sheet as the character designs. Draw the BACK VIEWS for my original real time strategy video game. Every character in the supplied atlas has turned away from camera walking towards the upper right, we see the BACK of their heads, shoulders, heels, upper back. We see NO FACES. Keep the distinctive designs, saturation, bright BLUE capes and clothes and RED orc, sharp high contrast 1990s fantasy pixel-art finish, high-angle from above and behind camera. Transparent background portrait 2:3 grid with precisely the SAME 6 rows, 4 columns. No merging sprites! Ensure all units are separated by transparent gaps. Each sprite must fit in its own square. Column 1: idle stance facing AWAY up-right. Column 2 and 3: different stride poses walking AWAY up-right. Column 4: action pose AWAY towards upper right. Row 1: blond worker wearing blue vest with small axe, striking in last frame. Row 2: plated soldier, steel helmet with royal blue plume, a blue shield, slashing in last frame. Row 3: blue hooded ranger with brown quiver and bow, aiming away in last. Row 4: green orc red armor, cleaver, striking in last frame. Row 5: mounted blue knight on brown horse, rearing in last frame. Row 6: blue wood catapult on wheels throwing arm lifting for last frame. View everything FROM BEHIND. No texts, no grid lines, no ground or shadows. 24 separate full body sprites.

## dist/art/props.webp

Paint an ORIGINAL fantasy RTS GAME ASSET SHEET on transparent alpha: FOUR ROWS, FOUR COLUMNS, sixteen small isolated cutouts. Each cutout fully padded and separated by transparent gutters, keep within regular invisible square cells. Compact, vivid, clean late-90s hand-detailed pixel-art sprites with highlights from top left, dark brown crisp outlines and pixel clusters, charming heroic, lush rich colors. 1:1 square canvas, perfectly orthogonal grid. No words, no text no frames no background, no floor or cast shadows. 
FIRST ROW is four highly readable resource ICONS to be used at 38x38: A) a pile of shiny yellow gold ingots with stacked gold coins, B) a tied bundle of three freshly cut big logs, C) busts of a pair of medieval cheerful human townsfolk in blue, D) single gold filigree hourglass with white sand.
SECOND ROW is four small outdoor scenery props to be placed on green grass around a town in a classic medieval RTS game map. three-quarter TOP-DOWN view of each object: A) a short horizontal segment of rugged 2-rail wooden split-rail fence with little wildflowers at base, B) stacked firewood log pile beside a small stump, C) noble medieval carved brown and golden lamp post with blue pennant and glowing warm lantern, D) wooden two-wheel cart full of grain sacks and two oak barrels.
THIRD ROW same high angle, game scenery: A) small thatched stone water well with bucket, B) single double direction wooden signpost with a blue cloth tied below the top, no words, C) small cluster of low boulders, mossy stones, tufts of grass, and tiny white flowers, D) clumps of bracken and purple wildflowers.
FOURTH ROW: Four small identical WHITE woolly sheep ANIMATION FRAMES. Black legs, black heads and cute fluffy wool. in three quarter overhead top-down view. Frame A facing to right idle pose. Frame B head down grazing to right. Frame C walking right first stride, D walking right second stride. No other subjects, no decorations. All sprites must be separate, keep them far apart with enough gutters to slice each cleanly.
