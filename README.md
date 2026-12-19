# 王國邊境 · 河谷守望 V31.3.1

[下載 Windows x64 離線自解壓檔](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v31.3.1-download/Riverwatch-V31.3.1-Setup-x64.exe)

執行自解壓檔，預設位置是 `C:\War_RTS`，完成後開啟 `C:\War_RTS\Riverwatch.exe`。若同名執行檔已存在，請選另一個資料夾。自解壓檔不需網路或管理員權限，請選擇有寫入權限的位置。

[下載 Windows x64 ZIP 版](https://raw.githubusercontent.com/hunag-yean/War_RTS/riverwatch-v31.3.1-download/Riverwatch-V31.3.1-Windows.zip)

本版修正樹冠在單位移動時閃爍的問題，支援 V31.3 存檔。

解壓縮後執行 `Riverwatch.exe`，不需要安裝 Godot。壓縮檔包含主程式與三份授權文件。

[四類建築、訓練佇列及快捷鍵](https://github.com/hunag-yean/War_RTS/blob/codex/riverwatch-v31.3.1/village/README.md)　·　[原始碼及實機畫面](https://github.com/hunag-yean/War_RTS/tree/codex/riverwatch-v31.3.1)

## 重新製作自解壓檔

將遊戲 ZIP 裡的四個檔案解壓到和 `Riverwatch.nsi` 同層的 `payload` 子資料夾。以 NSIS 3.11 執行 `makensis -INPUTCHARSET UTF8 Riverwatch.nsi` 即可產生 x64 自解壓檔。
