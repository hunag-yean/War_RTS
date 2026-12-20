# 王國邊境 · 河谷守望 V31.4

單人即時戰略　·　繁體中文　·　Godot 4.7.2 Standard

## 編隊與指令

數字鍵 1～0 只操作編隊。Ctrl 加數字建立或覆寫，單按數字選取，連按兩次將鏡頭移到隊伍中央。Shift 加數字加選該隊，Ctrl 加 Shift 加數字把目前選取補入該隊，Alt 加數字移除成員。軍隊、農民與建築都可以編隊。Tab 輪選同隊兵種，最後回到整隊。

選取農民後按 B 開啟建造。G 採集、R 維修、P 巡邏、H 駐守。右鍵點友方單位可以跟隨，空白鍵跳至近期受襲位置。舊版的自訂字母鍵組已改版，可從選單重新設定。

## 樹木顯示修正

同一排的樹冠依地圖位置及固定編號決定前後順序。農民採集或視野改變時，樹冠不再來回覆蓋。保留落葉、砍倒動畫與迷霧中的地形記憶，沿用 V31.3 的存檔格式。

## 四類生產建築

| 類別 | 星鐵王國 | 赤牙氏族 |
| --- | --- | --- |
| 步兵 | 兵營　盾衛、弓箭手、長槍兵、皇家弩手、投石車 | 兵營　狂戰士、獵手、獠牙矛兵、嗜血狂戰士、破城戰車 |
| 騎兵 | 馬廄　騎士、聖騎士 | 狼騎獸欄　狼騎兵、巨獸戰士 |
| 法術 | 修道院　牧師、法師 | 祭靈殿　薩滿、巫術師 |
| 空軍 | 飛艇港　王冠飛艇 | 戰艇塢　赤焰戰艇 |

- 選農民或苦工，按 B 開啟建造。主城升到二級才可建造騎兵與法術建築，三級可建造空軍建築。農民與苦工由各自主城訓練。
- 攻城工坊解鎖兵營的攻城器，法師塔解鎖法師或巫術師。皇家堡壘或戰爭祭壇解鎖各族精銳步兵和騎兵。
- 每棟建築各有五格，包含正在訓練的一格。每次點擊只加入一名，按順序出場。多選同類建築時，系統會把一筆訂單放入其中最短的佇列。已移除批量及自動連訓。
- 點佇列中的頭像取消該筆並退回費用。Shift 加點擊把等待中的一筆往前移一格，第一格保持原有進度。取消第一格時，下一名從零開始訓練。
- 飛艇能飛越河流、樹林與城牆。弓箭手、獵手、皇家弩手、法術兵、飛艇和升級過的防禦塔能對空。
- 讀取舊檔時，仍在兵營排隊的騎兵及法術兵會取消並退款。已出場的單位與其他有效訂單保留，舊的自動連訓關閉。

[前一版 V31.2 林地與通路](https://github.com/hunag-yean/War_RTS/blob/codex/riverwatch-v31.2/village/README.md)

## 操作

| 操作 | 功能 |
| --- | --- |
| 左鍵、拖曳、Shift 加選、雙擊 | 選取、框選、增減選取、選取目前畫面內同類兵種 |
| F10 | 戰局中開關選單 |
| F6、F7、F8 | 配樂、環境音、中文角色回應 |
| O | 主選單或地圖預覽開啟自訂遭遇戰，戰場選農民後開啟工坊 |
| K | 選取已完工的生產建築後開啟生產清單，可查看費用和解鎖條件 |
| 選農民後按「單棵」再左鍵點樹，或 Shift 加右鍵點樹 | 只採指定的一棵，保留相鄰林木 |
| Shift 加右鍵點地面 | 連續指定最多 12 個移動點，S 取消 |
| 右鍵 | 點地面移動，點友軍跟隨，點敵人集火，點資源採集，點工地或受損建築施工和維修 |
| 選取生產建築後按右鍵 | 在空地設定新兵的集結點 |
| I、L | 定位下一名閒置農民、查看最近受襲地點 |
| F、U、C | 全選農民、全選軍隊、派選取的部隊守前線 |
| Z | 全軍分為主路、側路和回防三隊，至少需要三名盾衛 |
| Q、W | 派選取的盾衛前往主路、側路烽火臺並移動鏡頭 |
| Y | 預告或停靠期間派選取的盾衛前往補給車 |
| 點右上角路名、補給列 | 定位目標，有駐守小隊時一併選取 |
| X | 盾衛沿路偵察，發現主堡後進攻 |
| F2 | 切換左欄和原介面，保留目前的戰局 |
| J | 有橋時切換「允許過橋」和「只走陸路」 |
| Home、V、End | 我方城鎮、全圖、已發現的敵方營地 |
| B | 選取農民後開啟建造。按右鍵或 Esc 取消放置 |
| T、Delete | 訓練清單第一種單位一名、確認後拆除建築 |
| M、A、P、H、S、G、R | 移動、沿路迎敵或集火、巡邏、駐守、停止、採集、維修 |
| Ctrl 加 1～0 | 建立編隊，單按叫回，連按兩次置中。瀏覽器可能保留部分組合鍵，也可用滑鼠右鍵在畫面下方設定編隊 |
| 滾輪、方向鍵、移到畫面邊緣、中鍵拖曳、小地圖 | 縮放、平移和定位。右鍵點小地圖可移動部隊 |
| 空白鍵、Pause、F1、Esc | 查看受襲位置、暫停、快捷鍵表、取消 |
| F3、F4、F5、Tab | 生產、戰術、戰報、輪選兵種 |

## 執行與測試

Windows x64 發行包的主程式為 `Riverwatch.exe`，Godot 專案入口為 `project.godot`。Web 版與 Windows 版分開存檔。

以下是 Godot 專案目錄下的回歸測試。測試檔案不包含在遊戲執行包。

```sh
godot --headless -s tests/classic_controls.gd
godot --headless --editor --import
godot --headless -s tests/schools.gd
godot --headless -s tests/production.gd
godot --headless -s tests/tree_order.gd
godot --headless -s tests/woodland.gd
godot --headless -s tests/maps.gd
godot --headless -s tests/maps.gd -- 0
godot --headless -s tests/opening.gd
godot --headless -s tests/projects.gd
godot --headless -s tests/tutorial.gd
godot --headless -s tests/arena.gd
godot --headless -s tests/checkpoint.gd
```

## 素材與授權

山脈、懸崖、橋梁、村莊環境、人物和建築採用依本作概念圖生成的 2D 圖像。赤牙戰士、苦工、敵方建築、旗幟和部分林木沿用本作 V24.4 素材。音效取樣自 [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) 和 [Versilian Studios Chamber Orchestra 2 Community Edition](https://github.com/sgossner/VSCO-2-CE)，兩者均採 CC0 1.0 授權。本作另做配器、合成與混音，來源及授權見 `art/KenneyLicense.txt`。引擎及相依元件授權收錄於 `art/GodotLicense.txt`，繁體中文介面使用 Noto Sans CJK TC 字型子集，授權收錄於 `art/FontLicense.txt`。Windows 壓縮檔將三份授權文件放在執行檔旁。
