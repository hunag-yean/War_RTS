# 王國盾衛 · Blender 原始檔

[SilverGuard.blend](SilverGuard.blend) 包含可編輯的網格、頂點色、骨架、蒙皮、動作、攝影機及三盞棚燈。造型以專案的 [B 款銀甲盾衛](../../godot/art/silverGuard.webp) 為參考，保留深藍盔纓、金邊盾和四芒星。戰場直接載入 [silver_guard.glb](../../godot/guard/silver_guard.glb)，不需要安裝 Blender。

## 檢查與編輯

1. 用 Blender 4.3.2 開啟原始檔。選取 `SilverGuard` 骨架，在「攝影表」切換至「動作編輯器」選取動作。視窗預設隱藏疊加層，可用右上角的疊加層按鈕顯示骨骼。按 F12 可用棚燈渲染。
2. 模型以公尺為單位，朝向 Blender 的 −Y，轉入 Godot 後面向 +Z。`Harness` 為盔甲與布料，`Starshield` 和 `Dawnblade` 是獨立網格。23 根骨骼中，`Shield` 和 `Sword` 各自跟隨握持的手。盔纓與戰裙的權重會隨姿勢變化。
3. 身體以骨盆為根節點，行走原地循環，戰場負責實際位移。每秒 40 幀，第 1 幀為起點。兩種攻擊的第 15 幀有 `Contact` 標記，對應 0.35 秒。調整出手動作時，請同步核對 [戰鬥判定](../../godot/battle.gd) 和 [整合測試](../../godot/tests/guard.gd)。
4. 手動編輯後，匯出 glTF 二進位格式，保留蒙皮、頂點色 `Enamel` 和全部 Actions。將各段起點移至零秒，停用播放範圍限制和燈光、攝影機匯出。保留兩種材質的名稱，供 Godot 區分金屬與布料。將 GLB 放回 `godot/guard/`，重新匯入後執行測試。

| 動作 | 時長 | 用途 |
| --- | --- | --- |
| Idle | 2.40 秒 | 重心變化、呼吸、盔纓擺動 |
| Walk | 0.50 秒 | 交替踏步，循環 |
| Attack | 0.75 秒 | 抬劍、斜斬、收勢 |
| Thrust | 0.75 秒 | 收劍、跨身前刺、回位 |
| Brace | 1.20 秒 | 抬盾、架盾與卸力 |
| Hit | 0.30 秒 | 受擊後仰 |
| Fall | 1.00 秒 | 失衡、仰倒、落地 |

## 從腳本重建

[build.py](build.py) 可重建幾何、頂點色、短距離環境遮蔽、骨架與七段關鍵影格。只在要重新產生完整資產時從儲存庫根目錄執行。這會覆寫 `.blend` 和 `.glb`，請先另存手動改過的版本。

```sh
blender --background --factory-startup --python-exit-code 2 --python studio/guard/build.py
godot --headless --path godot --import
godot --headless --path godot -s tests/guard.gd
```
