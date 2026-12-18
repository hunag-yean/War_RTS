# 王國邊境 · 河谷守望 V29.0

[下載 Windows x64 遊戲](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v29.0-download/Riverwatch-V29.0-Windows.zip) · [完整版 ZIP](https://github.com/hunag-yean/War_RTS/archive/refs/heads/riverwatch-v29.0-download.zip) · [原始碼提交](https://github.com/hunag-yean/War_RTS/commit/3316ac44d93e4fb60b76a1fec81d408802e70dd1)

解壓縮 Windows ZIP 後，雙擊 `Riverwatch.exe`。完整版內也有這份 ZIP，需另外解壓一次。Windows 版能離線遊玩。首次遊玩可選「新手教學」，或選「河谷戰役」進入第一關。

![河谷戰役](Guide/Campaign.png)

## 本版內容

- 王國與赤牙各九個戰鬥兵種，分族建築、城門與工地。按 F9 可切換美術。
- 五關單人戰役，各關可挑戰支線與限時星等。戰役和遭遇戰分別自動存檔。
- 128 × 128 遭遇戰可選五種地形、五級難度及自訂種子。探索古蹟取得物資，派農民修橋或下令部隊拆橋。
- 按 F3 檢視生產、F4 編隊、Tab 切換戰報。按戰報圖表標題可在軍隊人數與採集走勢之間切換。

![王國開局](Guide/Newborn.png)

## 檔案

| 位置 | 用途 |
| --- | --- |
| [操作說明](Guide/How-to-play.txt) | 快捷鍵、戰役與新功能 |
| [17 張實機畫面](Guide/) | 包含自訂設定、戰報、工坊及演示部隊。Elite 和 Troops 為測試編隊 |
| [專案](Source/village/) | Godot 4.7.2 Standard 匯入 project.godot，按 F5 |
| [網頁版](Web/) | 透過 HTTP 伺服器啟動，例 `python -m http.server 8000 --directory Web`，開啟 http://localhost:8000/ |
| [授權](Licenses/) | Godot、字型與音效 |
| [檔案校驗碼](SHA256SUMS.txt) | SHA-256 |

## 測試範圍

Godot 無畫面測試共 49 項，另抽測 1,000 張含不同地形的地圖。五關都使用遊戲指令測到勝利。壓力測試以 400 個單位開局模擬 100 步，長局測試加速跑完 36,000 步，相當於遊戲內兩小時。一般玩法每位玩家人口上限 100。

網頁版在 Chromium 測試。Windows 版已核對 x64 格式及封裝，並在 Linux 的 Godot 讀取內嵌遊戲資源，驗證 V28.0 存檔接續。尚未在原生 Windows 桌面或獨立顯示卡驗證幀率。
