# 王國邊境 · 河谷守望 V28.0

**[下載 Windows x64 遊戲包，約 93 MB](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v28.0-download/Riverwatch-V28.0-Windows.zip)**

在下載的 ZIP 上按右鍵，選「解壓縮全部」，開啟資料夾後雙擊 `Riverwatch.exe`。遊戲可離線執行，不必安裝 Godot。若下載沒有開始，可從上方檔案列表點選 `Riverwatch-V28.0-Windows.zip`，再按 **Download raw file**。

## 第一場怎麼玩

- **熟悉操作**　選「新手教學」，照右上角的五步指引，從採集、建造一路打到攻下敵方主堡。按 F10 隨時回主選單。教學不會覆蓋正式存檔。
- **試玩赤牙氏族**　選「自訂遭遇戰」，點「我方」切換為赤牙氏族。建議用種子 `60811`，選普通難度、主堡戰和雙方聯軍，點「套用並預覽」後按 Enter。這是單人遊戲，其他三軍由電腦指揮。可在左上角指示盟軍進攻或支援。
- **接續舊局**　同一裝置若還沒有 V28 進度，可讀取原有的 V27 存檔。讀檔後按空白鍵繼續。Windows 和網頁版分開儲存。
- **角色回應**　按 F8 開啟。語音使用裝置的中文音色，沒有合適音色時以字幕顯示。

[繁中操作手冊](Source/village/README.md) · [自訂遭遇戰](Guide/Setup.png) · [赤牙氏族](Guide/Clan.png) · [經濟調度](Guide/Economy.png) · [存讀檔](Guide/Saves.png)

![教學實機畫面](Guide/Lesson.png)

## 完整專案

[下載 Windows 遊戲、Web 部署檔、Godot 專案與圖文手冊](https://github.com/hunag-yean/War_RTS/archive/refs/heads/riverwatch-v28.0-download.zip)

解壓縮完整包後，請再解壓縮裡面的 Windows ZIP。可先看 `00-Start.txt` 和 `Guide` 內的實機截圖。若要開發，用 Godot 4.7.2 Standard 匯入 `Source/village/project.godot`，按 F5 執行。若要架設網頁版，請透過 HTTP 伺服器提供 `Web` 目錄的檔案。

此包對應 [原始碼 a91b077](https://github.com/hunag-yean/War_RTS/commit/a91b077baf2833c46aa4a78be3dfbb91deb9a57b)。各檔案的校驗碼見 [SHA256SUMS.txt](SHA256SUMS.txt)。已在 Linux 用 Godot 載入 Windows 執行檔的內嵌封包測試，尚未在 Windows 桌面實測。
