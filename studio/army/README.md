# 王國邊境 · 兩族 3D 兵種

[星鐵王國圖鑑](../../docs/kingdom-lineup.png) · [赤牙氏族圖鑑](../../docs/fang-lineup.png) · [六種攻擊示範](../../docs/army-actions.webp)

[sources](sources/) 中每份 Blender 專案包含一名兵種的網格、蒙皮、武器或機構、七段動作、攝影機和棚燈。原版[銀甲盾衛](../guard/SilverGuard.blend)保留在原位置。遊戲直接載入 [GLB](../../godot/army/)，不需要安裝 Blender。

## 在 Blender 編輯

用 Blender 4.3.2 開啟原始檔。選取 `Rig` 後在「攝影表 → 動作編輯器」切換 Action，進入姿勢模式後開啟右上角「顯示疊加層」就能看到骨架。頂點色圖層為 `Enamel`。造型共用盾衛的金屬、布料、皮革配色與環境遮蔽，星鐵王國以藍金和四芒星識別，赤牙氏族以紅黑、骨牙和血石識別。

| 星鐵王國 | 赤牙氏族 | 主要武器或機構 |
| --- | --- | --- |
| [王國盾衛](../guard/SilverGuard.blend) | [赤牙戰士](sources/red_raider.blend) | 劍盾、雙刃斧 |
| [長弓手](sources/blue_ranger.blend) | [森林食人妖](sources/red_spear.blend) | 箭袋、弓弦、箭與投矛 |
| [王家騎士](sources/blue_rider.blend) | [獨眼食人妖巨魔](sources/red_cyclops.blend) | 騎槍、釘頭木棒 |
| [聖誓騎士](sources/blue_elite.blend) | [雷瞳巨魔](sources/red_elite.blend) | 白馬、金鎚與雙頭戰鎚 |
| [日冕領主](sources/blue_hero.blend) | [戰鼓酋長](sources/red_hero.blend) | 王劍、狼牙棒與族徽圓盾 |
| [晨曦牧師](sources/blue_cleric.blend) | [血焰薩滿](sources/red_shaman.blend) | 日輪法杖、骨焰法杖 |
| [農民](sources/blue_worker.blend) | [苦工](sources/red_worker.blend) | 十字鎬、短斧 |
| [投石車](sources/blue_catapult.blend) | [碎岩車](sources/red_catapult.blend) | 輪軸、投臂和石彈 |
| [曙光戰鷹](sources/blue_flier.blend) | [赤翼飛龍](sources/red_flier.blend) | 翅膀、尾部、利爪與龍息 |
| [日帆戰艦](sources/blue_warship.blend) | [裂潮戰艦](sources/red_warship.blend) | 帆桁和兩舷艦砲 |
| [白帆運油船](sources/blue_tanker.blend) | [赤牙運油船](sources/red_tanker.blend) | 吊臂、纜繩、油桶 |

## 骨架和時間軸

- 以公尺為單位，Blender 朝 −Y，Godot 朝 +Z。人形共用 `Sword` 和 `Shield` 兩個手持物掛點。長弓手用 `Draw` 和 `Arrow` 分別控制弓弦和箭，拉弦時由兩節手臂反向運動學對準箭尾。騎士和馬共用一套骨架，沿馬側出手。
- 每秒 40 幀。待命、移動、兩種攻擊、防備、受擊、倒地依序使用 `Idle`、`Walk`、`Attack`、`Thrust`、`Brace`、`Hit`、`Fall`。非人形單位以相同名稱對應自己的動作。運油船的兩個攻擊欄位用於裝卸，沒有武器。
- 第 1 幀對應零秒。一般攻擊長 0.75 秒，第 15 幀出手。兩種巨魔長 1.10 秒，第 21 幀出手。近戰在 `Contact` 標記結算，遠程在該幀釋放投射物，抵達時才結算。戰場位移與命中由 [battle.gd](../../godot/battle.gd) 控制。
- 手動修改後，匯出二進位 glTF，保留所有 Actions、蒙皮、頂點色和材質名稱。逐幀取樣，各動作從零開始。關閉限制播放範圍、攝影機和燈光輸出。覆寫對應的 GLB 後，在 Godot 重新匯入，保留 40 FPS 及常數軌道設定。

## 從腳本重建

在儲存庫根目錄執行。重建會覆寫指定的 `.blend` 與 `.glb`，請先另存手動修改。可執行單一模型或用 Bash 重建指定兵種，省略 Bash 參數時會重建全部 21 種。

```sh
blender -b --factory-startup --python-exit-code 2 -P studio/army/build.py -- blue_ranger
bash studio/army/rebuild.sh blue_rider blue_elite
```

[workshop.py](../guard/workshop.py) 提供共用的網格、綁定、步態和動畫匯出。人形與武器在 [company.py](company.py)，坐騎在 [cavalry.py](cavalry.py)，飛行單位在 [wings.py](wings.py)，投石車和船在 [machines.py](machines.py)。

以下指令檢查原始檔的骨架、蒙皮權重與出手標記，並逐幀檢查兩名騎士的武器是否穿過坐騎。接著從 Godot 檢查全部兵種、動畫及戰場對應。

```sh
blender -b --factory-startup --python-exit-code 2 -P studio/army/verify.py
godot --headless --path godot --import
godot --headless --path godot -s tests/army.gd
```
