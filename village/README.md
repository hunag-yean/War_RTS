# 王國邊境 · 河谷守望 V31.2

單人即時戰略　·　繁體中文　·　Godot 4.7.2 Standard

## 本版變更

- 新開的 128 × 128 遭遇戰、AI 對戰與自由練習中，雙方採集區都有可砍伐的林帶。正面入口寬五格，側路寬三格。地圖生成會分別封住一個入口，確認另一條路能通往對方基地。無須過橋也能通行。
- 建築與預排工地可緊鄰其他建築和樹林。單位不能穿過建築、樹木或兩者相接的斜角。金礦周圍保留一格。拆除、摧毀、開關城門與砍倒樹木都會更新通路。
- 一般伐木會繼續找樹。單棵伐木只採完指定的樹，交回木材後待命。砍開的地面會留下樹樁與泥土，雙方都能走。迷霧中的變化要在我方看見後才會出現在畫面與小地圖。
- 敵兵有路時可從缺口入城。城內目標無路可達時，突襲部隊會接近入口並攻擊看得見的阻擋建築。偵察仍受視野限制。
- 開局全軍待命。舊存檔與十關戰役沿用原有地形。V31.2 會記錄單棵指令、林地變化與已發現的開口。桌面與網頁分開存檔。

[前一版說明](https://github.com/hunag-yean/War_RTS/blob/469197729cf239ca2cfd52438db6e154b25ade75/village/README.md)

## 操作

| 操作 | 功能 |
| --- | --- |
| 左鍵、拖曳、Shift 加選、雙擊 | 選取、框選、增減選取、選取目前畫面內同類兵種 |
| F10 | 回主選單，進行中的戰局會自動存檔 |
| F6、F7、F8 | 配樂、環境音、中文角色回應 |
| O | 主選單或地圖預覽開啟自訂遭遇戰，戰場選農民後開啟工坊 |
| K | 選取已完工且沒有訓練佇列的兵營後開啟兵種面板 |
| 選農民後按「單棵」再左鍵點樹，或 Shift 加右鍵點樹 | 只採指定的一棵，保留相鄰林木 |
| Shift 加右鍵點地面 | 連續指定最多 12 個移動點，S 取消 |
| 右鍵 | 點地面移動，點敵人集火，點資源採集，點工地或受損建築施工和維修 |
| 選取城鎮中心或兵營後按右鍵 | 在空地設定新兵的集結點 |
| I、L | 定位下一名閒置農民、查看最近受襲地點 |
| F、G、C | 全選農民、全選軍隊、派選取的部隊守前線 |
| Z | 全軍分為主路、側路和回防三隊，至少需要三名盾衛 |
| Q、W | 派選取的盾衛前往主路、側路烽火臺並移動鏡頭 |
| Y | 預告或停靠期間派選取的盾衛前往補給車 |
| 點右上角路名、補給列 | 定位目標，有駐守小隊時一併選取 |
| X | 盾衛沿路偵察，發現主堡後進攻 |
| P | 切換原版與新版特效，保留隊伍、指令與戰局 |
| F2 | 切換左欄和原介面，保留目前的戰局 |
| J | 有橋時切換「允許過橋」和「只走陸路」 |
| Home、V、End | 我方城鎮、全圖、已發現的敵方營地 |
| 1、2 或 B、3 | 蓋農舍、兵營、城鎮中心。按右鍵或 Esc 取消放置 |
| T、Delete | 訓練單位、確認後拆除建築 |
| M、A、U、D、S、E | 移動、沿路迎敵或集火、巡邏、原地防禦、停止、採集或維修 |
| Shift 或 Ctrl 加 4 至 9，之後按對應數字 | 編隊和叫回編隊。瀏覽器可能保留部分組合鍵 |
| 滾輪、方向鍵、中鍵拖曳、小地圖 | 縮放、平移和定位。右鍵點小地圖可移動部隊 |
| 空白鍵、H、R | 暫停、快捷鍵表、確認後重開 |
| F3、F4、Tab | 生產、戰術、戰報 |

## 執行與測試

Windows x64 發行包的主程式為 `Riverwatch.exe`，Godot 專案入口為 `project.godot`。Web 版與 Windows 版分開存檔。

以下是 Godot 專案目錄下的回歸測試。測試檔案不包含在遊戲執行包。

```sh
godot --headless --editor --import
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
