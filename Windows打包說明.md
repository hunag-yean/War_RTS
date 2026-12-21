# 產生並啟動 Riverwatch.exe

**只想玩遊戲**　已有 `Riverwatch.exe` 就直接雙擊。Windows x64 版的遊戲資料已內嵌，不需要安裝 Godot。

## 從 Git 原始碼產生執行檔

1. 關閉舊版遊戲，打開 `C:\War_RTS`。確認同一層有 `village` 資料夾與 [Build-Riverwatch.cmd](Build-Riverwatch.cmd)。
2. 雙擊 `Build-Riverwatch.cmd`。第一次需要連網，等到顯示 `Ready`，遊戲會自動開啟。
3. 下次直接開啟 `C:\War_RTS\village\build\windows\Riverwatch.exe`。更新程式碼或素材後，再執行一次第 2 步即可。

若 PowerShell 已在 `PS C:\War_RTS>`，也可以只執行這一行。

```powershell
.\Build-Riverwatch.cmd
```

只要產生檔案、不自動開啟遊戲時，使用 `.\Build-Riverwatch.cmd --build-only`。

## 首次執行與常見問題

- 適用於 Windows 10 1803 以上或 Windows 11 x64，使用系統的 `curl.exe` 和 Windows PowerShell。工具會優先使用 `C:\Tools\Godot` 已備妥的 4.7.2 Standard 版和同版匯出範本。
- 沒有安裝 Godot 也可以執行。指令會從 [Godot 官方 4.7.2 版本](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) 下載編輯器與 Windows x64 匯出範本所需的部分，共約 118 MiB，核對檔案後存放在 `%LOCALAPPDATA%\War_RTS\Godot-4.7.2`。工具保留在這台電腦，遊戲輸出只有一個 `Riverwatch.exe`。
- **出現 `CommandNotFoundException`，指出找不到 Godot**　舊版指令指定了電腦上不存在的路徑。請改用上面的 `.\Build-Riverwatch.cmd`。
- **找不到 `Build-Riverwatch.cmd`**　執行 `git branch --show-current` 確認目前分支。若已在 `codex/riverwatch-v31.6.16`，執行 `git pull --ff-only` 更新後再試。若只有遊戲執行檔，直接開啟即可。
- **下載或校驗失敗**　請確認網路可連上 GitHub 且允許分段下載，再重試。若公司網路限制分段下載，也可以手動將 Godot 4.7.2 Standard 解壓到 `C:\Tools\Godot`，開啟 `village\project.godot`，從 **Editor → Manage Export Templates** 裝好同版本範本後關閉編輯器，再執行上述指令。
