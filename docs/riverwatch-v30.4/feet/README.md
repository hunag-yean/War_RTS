# 王國邊境 · 河谷守望　V30.4 預覽 2

[左右對照影片](compare.mp4)　·　[新版完整畫面](review.mp4)　·　[遊戲操作](../../../village/README.md)　·　[第一版美術預覽](../)

進入對局後，用滑鼠選取步兵或農民，右鍵指定遠處空地。按 **Ctrl + F8** 切換這次修改前後的步伐。騎兵、巨獸與攻城器仍保留原有動作，依蹄子、腳掌或輪子的接地位置繪製影子。

| 影片時間 | 觀察位置 | 原版畫面 | 調整後 |
| --- | --- | --- | --- |
| 0 秒 | 雙腳站開的弓箭手與選取圈 | [站姿](Ready-before.png) | [站姿](Ready.png) |
| 1.4 秒 | 王國盾衛與農民交替跨步 | [行進](BlueWalk-before.png) | [行進](BlueWalk.png) |
| 4.6 秒 | 反向走動時的支撐腳 | [折返](BlueReturn-before.png) | [折返](BlueReturn.png) |
| 7.2 秒 | 赤牙戰士、獵手與苦工 | [行進](FangWalk-before.png) | [行進](FangWalk.png) |
| 13 秒 | 兩軍接戰與倒地陰影 | [交鋒](Clash-before.png) · [倒地](Melee-before.png) | [交鋒](Clash.png) · [倒地](Melee.png) |

兩段為 Godot 4.7.2 實機無聲擷取，長 21 秒，每秒 40 格。兩版使用相同地圖種子 60811、預設站位與移動指令，部隊行軍、攻擊與傷亡由遊戲系統決定。左右片各取原畫面中央 728 × 610 的戰場區域。新版完整畫面保留 1280 × 720 與操作介面。擷取幀率由離線腳本指定，遊玩效能依裝置而異。下載此目錄並開啟 `index.html` 可離線觀看對照，支援半速與逐張拖曳。

## 重現步驟

在專案的 `village` 目錄執行。前兩項驗證腳底位置、踏步、方向、切換與倒地。擷取影片須有圖形顯示環境，兩份 RGB 檔共需約 4.65 GB。若只想看單張畫面，第一條擷取指令可省略，第二條的 `movie` 也可以省略。

```sh
godot --headless -s tests/sole_table.gd
godot --headless -s tests/footwork.gd
mkdir -p /tmp/riverwatch-old /tmp/riverwatch-new
godot --audio-driver Dummy --rendering-method gl_compatibility --script res://tests/review_feet.gd -- /tmp/riverwatch-old movie before
godot --audio-driver Dummy --rendering-method gl_compatibility --script res://tests/review_feet.gd -- /tmp/riverwatch-new movie
ffmpeg -f rawvideo -pixel_format rgb24 -video_size 1280x720 -framerate 40 -i /tmp/riverwatch-new/after.rgb -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p -movflags +faststart /tmp/riverwatch-new/review.mp4
```
