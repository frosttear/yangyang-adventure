# 羊羊大冒险（暂名）

基于《羊羊大闯关》背景设定的独立 2D 横版探索游戏。

## 世界观

主角羊羊是一只银灰虎斑小猫。原作里的伙伴有浅褐色泰迪仔仔和银白色长毛高地猫枫叶。积木花园、弹弹工坊、屋顶集市、雪坡驿站和潮汐灯塔都是这个世界里的地点，新作会在设计讨论中决定使用哪些地点和角色。

## 屋顶集市原型

用 Godot 4 打开 [project.godot](project.godot)，按 F5 运行，在标题画面选择「开始游戏」。和仔仔说话，经木箱和窗台跳上雨棚，把围巾拨到街上，再捡起来还给仔仔。

| 按键 | 操作 |
|---|---|
| ← / → 或 A / D | 移动 |
| Shift | 跑 |
| 空格 | 跳 |
| ↓ 或 S | 从当前平台垂直下跳 |
| E | 对话、拾取和归还 |
| F | 拨爪 |
| J | 打开或关闭任务日志 |

场景使用本次提供的小镇、道具和角色素材。羊羊的行走、跑动、跳跃、待机和拨爪，以及仔仔的指路动画已接入。

触屏设备会显示屏幕控件。左侧拖动移动，推到底奔跑，右侧可点按互动、拨爪、下跳和跳跃。移动与动作按钮支持同时按住。右上角可打开任务日志，查看所有进行中和已完成的任务。

第一章路线、技术注意事项和接续计划见 [项目计划与交接](PROJECT.md)。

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
cp web/loading.webp build/web/
python3 -m http.server 8000 --directory build/web
```

浏览器打开 `http://localhost:8000`，点击游戏画面后使用键盘。触屏设备横屏游玩，转回竖屏时会暂停并显示转屏提示。界面字体随游戏打包，新增中文文案时需更新字形子集。

### EdgeOne Pages

导入 GitHub 仓库，生产分支选 `main`，框架选自定义，根目录为 `./`。[edgeone.json](edgeone.json) 已配置安装命令 `true`、构建命令 `bash scripts/build-edgeone.sh` 和输出目录 `build/edgeone`。

关联仓库后，EdgeOne 会在 `main` 更新时运行构建脚本并发布输出目录。脚本默认使用 Godot 4.7.2，自动下载编辑器和缺失的 Web 导出模板。本地可设置 `GODOT_BIN` 使用已安装的同版本编辑器。

EdgeOne 产物以 gzip 形式发布引擎，由浏览器流式解压。引擎和加载脚本按内容哈希命名，可长期缓存。打包时递归检查全部发布文件，任一文件达到 25,000,000 字节即中止构建。
