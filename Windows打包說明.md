# 王國邊境・河谷守望｜Windows 打包操作說明

適用於 Windows x64、PowerShell、Godot 4.7.2 Standard。以下以 Git 專案位於 `C:\War_RTS` 為例。

**打包順序**　確認版本 → 匯入素材 → 匯出執行檔 → 試跑 → 需要分享時再壓縮。

| 項目 | 路徑 |
| --- | --- |
| 遊戲專案 | `C:\War_RTS\village\project.godot` |
| 匯出設定 | `C:\War_RTS\village\export_presets.cfg` |
| 打包完成的遊戲 | `C:\War_RTS\village\build\windows\Riverwatch.exe` |

自己試玩做到第 3 步即可。專案已將遊戲資料嵌入 `Riverwatch.exe`，執行時無須另裝 Godot 或攜帶 `.pck`。

## 首次準備

1. 從 [Godot 4.7.2 官方下載頁](https://godotengine.org/download/archive/4.7.2-stable/) 下載 Windows x86_64 **Standard** 版。解壓縮到 `C:\Tools\Godot`，保留兩個 `.exe` 在同一層。
2. 開啟 `Godot_v4.7.2-stable_win64.exe`，在專案管理員按「匯入」，選取 `C:\War_RTS\village\project.godot` 並開啟專案。
3. 在編輯器選 **Editor → Manage Export Templates**，下載並安裝相同版本的匯出範本。已有官方 `.tpz` 檔也可選 **Install from File**。完成後關閉編輯器。

下次打包可直接從第 1 步開始。下方指令使用 Godot 附帶的 `_console.exe`，可在 PowerShell 看到匯出結果。若已將 Godot 放在別處，只需調整第 2 步的 `$Godot` 路徑。

## 1. 確認要打包的版本

開啟 PowerShell，逐行執行。

```powershell
Set-Location -LiteralPath 'C:\War_RTS'
git status --short --branch
```

要打包本機目前的程式碼，可直接到第 2 步。需要同步 GitHub 時，先確認沒有尚未保存的本機修改，再逐行執行下列指令。任何一行失敗就先停下來。

```powershell
git fetch origin
git switch codex/riverwatch-v31.5
git pull --ff-only origin codex/riverwatch-v31.5
git log -1 --oneline
```

以上以 V31.5 為例。日後打包其他版本，將兩處分支名稱一起換成該版本的原始碼分支。若目錄裡只有已打包的遊戲、找不到 `village\project.godot`，請先取得 [War_RTS 原始碼](https://github.com/hunag-yean/War_RTS/tree/codex/riverwatch-v31.5)。

## 2. 匯入素材並匯出 Windows 執行檔

先關閉正在執行的 `Riverwatch.exe`。將下列整段貼入 PowerShell。重複打包會更新同名執行檔，若要保留舊版，請先另存。

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $Godot = 'C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe'
    $Project = 'C:\War_RTS\village'
    $Out = Join-Path $Project 'build\windows'
    $Exe = Join-Path $Out 'Riverwatch.exe'

    if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw "找不到 Godot，請確認 $Godot" }
    if (-not (Test-Path -LiteralPath "$Project\project.godot")) { throw "找不到遊戲專案，請確認 $Project" }
    New-Item -ItemType Directory -Path $Out -Force | Out-Null

    & $Godot --headless --path $Project --import
    if ($LASTEXITCODE -ne 0) { throw '素材匯入失敗，請查看上方錯誤訊息。' }

    & $Godot --headless --path $Project --export-release 'Windows Desktop' $Exe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $Exe -PathType Leaf)) {
        throw '匯出失敗，請檢查 Windows 匯出範本和上方錯誤訊息。'
    }

    Copy-Item -Path "$Project\art\*License.txt" -Destination $Out -Force
    Get-Item -LiteralPath $Exe | Format-List FullName, Length, LastWriteTime
}
```

完成後核對 `LastWriteTime` 是這次打包的時間。若有錯誤，目錄內可能仍留著舊版執行檔。

## 3. 試跑遊戲

在檔案總管雙擊 `Riverwatch.exe`，或在 PowerShell 執行下列指令。

```powershell
Start-Process -FilePath 'C:\War_RTS\village\build\windows\Riverwatch.exe'
```

確認主選單版本正確、中文與圖片正常，再開一場自由練習。V31.5 可選取農民、按 `B` 開啟建築清單，再右鍵點空地，確認農民移動時清單保持在原分頁。

## 4. 製作分享用 ZIP（選用）

試跑完成後關閉遊戲。以下指令只收錄執行檔與三份授權文件。若已存在同名 ZIP，會更新該檔案。

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $Project = 'C:\War_RTS\village'
    $Out = Join-Path $Project 'build\windows'
    $Version = (Select-String -LiteralPath "$Project\project.godot" -Pattern '^config/version="([^"]+)"').Matches[0].Groups[1].Value
    $Zip = Join-Path $Project "build\Riverwatch-V$Version-Windows.zip"
    $Files = @(
        "$Out\Riverwatch.exe"
        "$Out\GodotLicense.txt"
        "$Out\FontLicense.txt"
        "$Out\KenneyLicense.txt"
    )
    Compress-Archive -LiteralPath $Files -DestinationPath $Zip -Force
    Get-Item -LiteralPath $Zip | Format-List FullName, Length, LastWriteTime
}
```

V31.5 的成品位於 `C:\War_RTS\village\build\Riverwatch-V31.5-Windows.zip`。收到 ZIP 的玩家解壓縮後即可開啟 `Riverwatch.exe`。

## 常見問題

| 狀況 | 處理方式 |
| --- | --- |
| 找不到 `Build-Riverwatch.cmd` | 直接執行第 2 步。這個流程不需要桌面的批次檔。 |
| 找不到 `_console.exe` | 檢查解壓縮後是否多了一層資料夾，將 `$Godot` 改為檔案的完整路徑。 |
| 出現 `Missing export templates` | 回到首次準備第 3 項，確認已安裝與 Godot 版本相符的匯出範本。 |
| 找不到 `Windows Desktop` | 確認 `$Project` 指向 `village` 且同層有 `export_presets.cfg`。 |
| 打包後仍看到舊版 | 核對 Git 分支和匯出時間，開啟 `village\build\windows` 裡的新檔，避免誤開 `C:\War_RTS\Riverwatch.exe` 舊副本。 |
