# 王國邊境 · 河谷守望 V30.0

**[下載 Windows x64 遊戲](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v30.0-download/Riverwatch-V30.0-Windows.zip)**　·　[完整包 ZIP](https://github.com/hunag-yean/War_RTS/archive/refs/heads/riverwatch-v30.0-download.zip)　·　[原始碼提交](https://github.com/hunag-yean/War_RTS/commit/6945d24e7cf3c1cfcae14d46677d0409d6a6da51)

要在電腦玩，下載上方 Windows ZIP，解壓縮後雙擊 `Riverwatch.exe`。完整包則需再解壓裡面的 Windows ZIP。支援離線單人遊玩。

![AI 挑戰](Guide/Duel.png)

## 建議的第一局

1. 按「AI 對戰」，選「河谷急襲」和「普通」。想自己操作就點「我來指揮」。
2. 想先看電腦操作就點「AI 代打觀戰」。開局會自動採集、建造和分兵，左上方可接手。這三場挑戰不影響正式存檔。
3. 接手後按 F 選農民，右鍵點金礦或樹木。按 G 選全軍，F4 調整號令。Tab 看戰報，F10 回主選單。

![AI 發展城鎮](Guide/Captain.png)

## 戰役與遭遇戰

- 在「河谷戰役」右上方切換王國篇或赤牙篇。兩章共十關，共用一個戰役續玩欄，星等分開保存。
- 「自訂遭遇戰」提供五種地形、五級難度、單挑和聯軍。點「收藏／分享」可儲存常用設定，或輸入 `608112341310116` 重現範例地圖。
- 兩族各有九種作戰單位。按 Shift + F9 切換動作美術，F9 切換舊版，F4 選隊形與全軍號令。

[戰役](Guide/FangCampaign.png)　·　[戰術](Guide/Orders.png)　·　[收藏](Guide/Book.png)　·　[戰報](Guide/Journal.png)　·　[部隊展示](Guide/Elite.png)

## 包內資料

`Guide` 有繁體中文操作手冊與 23 張實機截圖。用 Godot 4.7.2 Standard 匯入 `Source/village/project.godot` 後按 F5 即可執行原始專案。`Web` 可由 HTTP 伺服器提供，網頁版需要 WebGL 2。授權和校驗碼分別放在 `Licenses` 與 `SHA256SUMS.txt`。

Godot 模擬及瀏覽器版已測試。Windows 版已核對 x64 格式、載入內嵌遊戲資料並測試壓縮檔完整性，尚未在原生 Windows 執行。
