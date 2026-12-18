# 王國邊境 · 河谷守望　V29.4 美術預覽

[觀看或下載實機影片](review.mp4)　·　[聚落全景](Settlement.png)　·　[隊形預覽](Slots.png)　·　[河岸近戰](Duel.png)

用瀏覽器開啟此資料夾的 `index.html` 可以離線看片、半速播放、拖曳分隔線比對新舊畫法。若 GitHub 只顯示檔案資訊，請選 **Download raw file**。遊戲專案在 [village](../../village)，使用 Godot 4.7.2。

| 時間 | 場景 | V29.3 畫法 | V29.4 預覽 |
| --- | --- | --- | --- |
| 0.0 秒 | 王國農民採金、伐木 | [舊畫面](Work-old.png) | [工具動作](Work.png) |
| 2.8 秒 | 農舍興建與完工 | [舊工地](Build-old.png) | [地基](Foundation.png) · [木架](Build.png) · [屋架](Rafters.png) · [完工](Settlement.png) |
| 12.2 秒 | 盾衛與赤牙狂戰士接戰 | [舊交戰](Duel-old.png) | [出劍與揮斧](Duel.png) |

![盾衛與赤牙狂戰士在河岸交鋒](Duel.png)

## 畫面範圍

- 首批逐格動作涵蓋王國盾衛、赤牙狂戰士及王國農民的側向動作。其他兵種和角度仍使用既有畫法。盾衛舉盾是受擊表演，未增加格擋機率。
- 本次建築範例為王國農舍。測試腳本另外對完工的農舍施加傷害，擷取[失火](Fire.png)與[倒塌](Rubble.png)兩張靜態畫面。
- 在戰場按 **Shift + F9** 可即時切換本次動作與 V29.3 畫法。按 **F9** 可切換舊美術。比對圖在同一程式、同一個模擬時刻拍攝，兩張圖共用新版介面。
- 無聲影片為 1280 × 720、每秒 20 幀。兩段場景均使用地圖種子 60811。為便於辨識，腳本安排了工人、樹木和兩組戰士的位置。採集、建造、移動、攻擊、受傷與死亡由遊戲模擬，兩段之間重新開局。

## 重新擷取

在 `village` 目錄先匯入專案，建立輸出資料夾後，使用有圖形顯示的 Godot 4.7.2 執行下列命令。需要 FFmpeg 才能編碼 MP4。只需靜態圖片時可省略第一個命令末尾的 `movie`。擷取程式不會寫入對戰存檔。

```sh
godot --audio-driver Dummy --rendering-method gl_compatibility --path . --script res://tests/review294.gd -- /tmp/riverwatch-capture movie
ffmpeg -framerate 20 -i /tmp/riverwatch-capture/frames/f%04d.png -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart review.mp4
```
