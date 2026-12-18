# 王國邊境 · 河谷守望 V27.0

**[直接下載 Windows 遊戲包](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v27.0-download/Riverwatch-V27.0-Windows.zip)**　約 86 MB，適用於 Windows x64。

1. 在電腦上對 `Riverwatch-V27.0-Windows.zip` 按右鍵，選「解壓縮全部」。
2. 開啟解壓後的資料夾，雙擊 `Riverwatch.exe`。遊戲可離線執行，無須安裝 Godot。
3. 選「開始新局」進入 128 × 128 格戰場，跟隨畫面下方的採集與建造指引。

若瀏覽器沒有自動下載，請在上方的檔案列表點選 `Riverwatch-V27.0-Windows.zip`，再點右側的 **Download raw file**。

## 這一版可以玩什麼

主堡戰和烽火戰都可自訂地圖種子與起始方位。想玩兩軍對兩軍，在「自訂遭遇戰」選「雙方聯軍」，點「套用並預覽」與「開始遊戲」。其他三軍由電腦指揮。

- 選農民按 **O** 建造工坊建築，兵營完工後選兵營按 **K** 挑兵種，按 **T** 訓練。
- 按 **F10** 回主選單，戰場左上「選單」→「存檔與讀檔」可使用三格手動存檔。
- [操作手冊](Source/village/README.md)　·　[完整地圖](Guide/Full-map.png)　·　[存檔畫面](Guide/Manual-saves.png)

![開局畫面](Guide/Village.png)

## 完整專案

[打包下載 Windows 遊戲、Godot 專案、Web 部署檔與繁中手冊](https://github.com/hunag-yean/War_RTS/archive/refs/heads/riverwatch-v27.0-download.zip)

解壓縮完整包後，請再解壓縮裡面的 Windows 遊戲包。操作說明見 `00-Start.txt`，Godot 4.7.2 專案可用 `Source/village/project.godot` 開啟。

遊戲版本對應 [原始碼 4f824f2](https://github.com/hunag-yean/War_RTS/commit/4f824f26cc1005f10bb8b34086bb0ce587cad62d)。已測試 Godot 載入匯出封包後的單人遊戲流程，尚未在 Windows 桌面實測。
