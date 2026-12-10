# 羊羊小猫探险（暂名）

基于《羊羊大闯关》背景设定的独立 2D 横版探索游戏。

## 世界观

主角羊羊是一只银灰虎斑小猫。原作里的伙伴有浅褐色泰迪仔仔和银白色长毛高地猫枫叶。积木花园、弹弹工坊、屋顶集市、雪坡驿站和潮汐灯塔都是这个世界里的地点，新作会在设计讨论中决定使用哪些地点和角色。

## 屋顶集市原型

用 Godot 4 打开 [project.godot](project.godot)，按 F5 运行。和仔仔说话，经木箱和窗台跳上雨棚，把围巾拨到街上，再捡起来还给仔仔。

| 按键 | 操作 |
|---|---|
| ← / → 或 A / D | 移动 |
| Shift | 跑 |
| 空格 | 跳 |
| E | 对话、拾取和归还 |
| F | 拨爪 |

场景使用本次提供的小镇、道具和角色素材。羊羊的行走、跑动、跳跃、待机和拨爪，以及仔仔的指路动画已接入。

## 角色照片

- [羊羊](references/photos/yangyang/)有睁眼、午睡、绿垫午睡和仰躺在猫抓盆里的四张实拍。
- [枫叶](references/photos/maple/)有书架旁和从纸盒探头的两张实拍。

照片沿用《羊羊大闯关》图鉴的裁切版，供角色设计参考。

## Web 版

安装与 Godot 编辑器版本对应的 Web 导出模板，在项目目录执行以下命令。Web 预设使用单线程模式。

```sh
mkdir -p build/web
godot --headless --path . --editor --import --quit
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --directory build/web
```

浏览器打开 `http://localhost:8000`，点击游戏画面后使用键盘。界面字体随游戏打包，新增中文文案时需更新字形子集。
