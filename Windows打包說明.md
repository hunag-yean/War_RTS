# 產生並啟動 Riverwatch.exe

**已有 `Riverwatch.exe`**　直接雙擊即可玩。Windows x64 版只需這個檔案，遊戲資料已內嵌，不用安裝 Godot。

## 從原始碼產生執行檔

首次建置需要 [Godot 4.7.2 Standard（Windows x64）](https://godotengine.org/download/archive/4.7.2-stable/)。解壓到 `C:\Tools\Godot`，開啟 `C:\War_RTS\village\project.godot`，從 **Editor → Manage Export Templates** 安裝同版本匯出範本，再關閉編輯器。

關閉舊版遊戲，將下方整段貼到 PowerShell。若 Godot 放在其他位置，只需改 `$Godot` 那一行。

```powershell
& {
    $ErrorActionPreference = 'Stop'
    $Godot = 'C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe'
    $Project = 'C:\War_RTS\village'
    $Exe = "$Project\build\windows\Riverwatch.exe"

    New-Item -ItemType Directory -Force -Path "$Project\build\windows" | Out-Null
    & $Godot --headless --path $Project --import
    if ($LASTEXITCODE -ne 0) { throw '素材匯入失敗' }
    & $Godot --headless --path $Project --export-release 'Windows Desktop' $Exe
    if ($LASTEXITCODE -ne 0) { throw '執行檔匯出失敗' }
    Start-Process -FilePath $Exe
}
```

成功後遊戲會自動開啟。下次直接雙擊 `C:\War_RTS\village\build\windows\Riverwatch.exe`。只有更新原始碼或素材後，才需要重新產生執行檔。
