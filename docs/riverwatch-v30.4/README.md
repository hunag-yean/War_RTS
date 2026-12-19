# 王國邊境 · 河谷守望　V30.4 美術預覽

[正式版行軍與特殊建築實機影片](convoy.mp4)　·　王國與赤牙各一組。前段以遊戲指令前進，後段快速依序展示施工、成形、受損及倒塌狀態。建築採兩族現有原畫、木架與動態破口組合，沒有替換原本的建造判定。

[預覽 2　角色的腳步、接地陰影與倒地動作](feet/)

[下載 23 秒實機影片](review.mp4)　·　[王國聚落](KingdomTown.png)　·　[赤牙聚落](ClanTown.png)　·　[城門交戰](Clash.png)　·　[礦區調度](Dispatch.png)

下載這個目錄，瀏覽器開啟 `index.html` 即可離線觀看影片、半速播放和拖曳新舊畫面對照。GitHub 若只顯示檔案資訊，可按 **Download raw file**。原始專案在 [village](../../village)。遊戲中按 Ctrl + F9 切換本次畫法。F9 和 Shift + F9 仍然保留。

| 影片段落 | V30.3 畫法 | V30.4 預覽 |
| --- | --- | --- |
| 0 秒　王國 | [工地](Kingdom-old.png) · [受損](KingdomDamage-old.png) | [地基](KingdomBase.png) · [木架](Kingdom.png) · [完工](KingdomTown.png) · [受損](KingdomDamage.png) · [倒塌](KingdomRuin.png) |
| 7.5 秒　赤牙 | [工地](Clan-old.png) · [受損](ClanDamage-old.png) | [地基](ClanBase.png) · [木架](Clan.png) · [完工](ClanTown.png) · [受損](ClanDamage.png) · [倒塌](ClanRuin.png) |
| 15 秒　城門交戰 | [接戰](Clash-old.png) · [混戰](Melee-old.png) | [接戰](Clash.png) · [混戰](Melee.png) |

## 畫面來源與重現

Godot 4.7.2，1280 × 720，20 fps 無聲實機擷取。兩族工地都使用種子 60811、相同位置與 1.54 倍鏡頭。另以 1.56 倍鏡頭展示十二人混戰。同一組新舊對照固定在同一模擬時間和倍率，V30.3 畫法是以本版內建的切換功能呈現。兩族六座建築各使用五張專屬圖，第三階段進入完工外觀，進度滿額後才啟用功能。其他特殊建築仍沿用之前的圖。

擷取腳本預先安排資源、科技、站位與建築傷害。三位工人透過正式建造指令同步施工，施工兩倍速，受損與戰鬥原速。部隊自行尋敵、攻擊、治療及結算傷亡。測試不寫入玩家存檔。影片幀率由離線擷取指定，無法代表裝置實際遊玩效能。

在 village 目錄以有畫面的 Godot 執行，輸出目錄須先建立。

```sh
mkdir -p /workspace/Show304
godot --audio-driver Dummy --rendering-method gl_compatibility --path . --script res://tests/review304.gd -- /workspace/Show304 movie
ffmpeg -f rawvideo -pixel_format rgb24 -video_size 1280x720 -framerate 20 -i /workspace/Show304/review.rgb -c:v libx264 -crf 18 -preset fast -pix_fmt yuv420p -movflags +faststart /workspace/Show304/review.mp4
```
