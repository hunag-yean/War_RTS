; Build with NSIS 3.11. Pass /DPAYLOAD=<folder> or extract the portable ZIP into payload.
Target amd64-unicode
Unicode true
RequestExecutionLevel user
ManifestDPIAware true
SetCompressor /SOLID lzma
SetCompressorDictSize 32
CRCCheck force
AllowSkipFiles off
!include "MUI2.nsh"
!ifndef PAYLOAD
  !define PAYLOAD "payload"
!endif
Name "王國邊境 · 河谷守望 V31.3.1"
OutFile "Riverwatch-V31.3.1-Setup-x64.exe"
InstallDir "C:\War_RTS"
BrandingText "Riverwatch  V31.3.1   ·   Windows x64"
VIProductVersion "31.3.1.0"
VIAddVersionKey "ProductName" "王國邊境 · 河谷守望"
VIAddVersionKey "ProductVersion" "31.3.1"
VIAddVersionKey "FileDescription" "Riverwatch offline package for Windows x64"
VIAddVersionKey "FileVersion" "31.3.1.0"
VIAddVersionKey "LegalCopyright" "Third-party licenses included with game files"
!define MUI_DIRECTORYPAGE_TEXT_TOP "選擇遊戲資料夾。解壓後，開啟資料夾內的 Riverwatch.exe 即可遊玩。$\r$\n$\r$\n遊戲已內含引擎，無須安裝 Godot。既有檔案將保留。"
!define MUI_PAGE_HEADER_TEXT "選擇遊戲資料夾"
!define MUI_PAGE_HEADER_SUBTEXT "王國邊境 · 河谷守望 V31.3.1"
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE CheckDestination
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "遊戲已解壓完成"
!define MUI_FINISHPAGE_TEXT "開啟下列檔案即可遊玩。$\r$\n$\r$\n$INSTDIR\Riverwatch.exe"
!define MUI_FINISHPAGE_RUN "$INSTDIR\Riverwatch.exe"
!define MUI_FINISHPAGE_RUN_TEXT "啟動王國邊境"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_LANGUAGE "TradChinese"

Function CheckDestination
  IfFileExists "$INSTDIR\Riverwatch.exe" 0 ready
  MessageBox MB_ICONEXCLAMATION|MB_OK "這個資料夾已有 Riverwatch.exe，原檔會保留。請選擇另一個資料夾，或將舊版移到別處再試。" /SD IDOK
  SetErrorLevel 2
  Abort
  ready:
  SetErrorLevel 0
FunctionEnd

Section "Riverwatch"
  Call CheckDestination
  SetOutPath "$INSTDIR"
  SetOverwrite off
  File "${PAYLOAD}\FontLicense.txt"
  File "${PAYLOAD}\GodotLicense.txt"
  File "${PAYLOAD}\KenneyLicense.txt"
  File "${PAYLOAD}\Riverwatch.exe"
SectionEnd
