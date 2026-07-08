# SpotiLyric

<p align="right">
  <a href="./README.md">English</a> | 简体中文
</p>

把 Spotify 实时歌词放进 macOS 菜单栏。

SpotiLyric 是一个轻量的开源 macOS 应用。它会读取本机 Spotify 当前播放状态，并把同步歌词显示在菜单栏，或显示为一个小巧的桌面悬浮歌词窗口。

## 预览

![SpotiLyric 菜单栏歌词](docs/images/menu-bar.png)

![SpotiLyric 悬浮歌词](docs/images/floating.png)

## 功能

- 在 macOS 菜单栏显示实时同步歌词
- 可选桌面悬浮歌词窗口
- 支持多种显示方式：
  - 仅菜单栏歌词
  - 仅悬浮窗歌词
  - 菜单栏 + 悬浮窗
- 不需要 Spotify OAuth 登录
- 通过 AppleScript 读取本机 Spotify 播放状态
- 使用 [LRCLIB](https://lrclib.net/) 获取同步歌词
- 精确匹配失败时，会尝试模糊搜索歌词
- 本地歌词缓存
- 可调节歌词时间偏移
- 悬浮歌词窗口可调整大小
- 内置诊断窗口和本地日志

## 下载

从 GitHub Releases 下载最新版本：

```text
SpotiLyric-vx.y.z.zip
```

然后：

1. 解压 zip。
2. 把 `SpotiLyric.app` 拖到「应用程序」文件夹。
3. 第一次打开时，右键点击 `SpotiLyric.app`，选择「打开」。
4. macOS 请求自动化权限时，允许 SpotiLyric 控制 Spotify。
5. 通过菜单栏图标打开设置。

目前发布包还没有做 Apple Developer 签名和公证，所以第一次打开时 macOS 可能会提示无法验证开发者。这是预期情况，右键 → 打开即可。

## 系统要求

- macOS 14 或更高版本
- Spotify for Mac
- 获取歌词时需要网络连接

## 工作原理

SpotiLyric 不是直接读取 Spotify 内部显示的歌词。

它的流程是：

1. 通过 AppleScript 从本机 Spotify 读取当前播放歌曲。
2. 使用歌名、艺人、专辑和时长查询 LRCLIB。
3. 如果精确查询失败，继续尝试 LRCLIB 模糊搜索。
4. 解析带时间轴的 LRC 歌词。
5. 根据 Spotify 当前播放进度匹配当前歌词行。

因此可能会出现一种情况：Spotify 里能看到歌词，但 SpotiLyric 找不到。原因是 Spotify 使用自己的授权歌词来源，而 SpotiLyric 当前使用的是 LRCLIB。

## 权限说明

首次使用时，macOS 可能会询问是否允许 SpotiLyric 控制 Spotify。这个权限用于读取：

- 当前歌曲名
- 艺人
- 专辑
- 播放进度
- 播放/暂停状态

之后也可以在这里修改权限：

```text
系统设置 → 隐私与安全性 → 自动化
```

## 诊断信息

如果歌词没有加载，可以打开：

```text
菜单栏图标 → 诊断信息…
```

日志文件位置：

```text
~/Library/Logs/SpotiLyric/spotilyric.log
```

诊断窗口可以帮助判断问题属于哪一种：

- Spotify 没有运行
- 当前没有播放歌曲
- LRCLIB 精确查询失败
- LRCLIB 模糊搜索失败
- 找到了歌词，但没有同步时间轴
- 网络或 API 错误

## 从源码构建

```shell
scripts/build-app.sh release
open build/SpotiLyric.app
```

开发时可以运行：

```shell
swift run SpotiLyric
```

这个项目使用 Swift Package 管理源码，`.app` 应用包由 `scripts/build-app.sh` 组装。

## 打包 release zip

```shell
scripts/package-release.sh 0.1.0
```

会生成：

```text
build/SpotiLyric-v0.1.0.zip
build/SpotiLyric-v0.1.0.zip.sha256
```

把 zip 上传到 GitHub Releases 即可。

## 截图素材

建议准备这些 README 素材：

```text
docs/images/menu-bar.png
docs/images/floating.png
docs/images/settings.png   # 可选
docs/images/demo.gif       # 可选
```

当前 README 已经展示了 `menu-bar.png` 和 `floating.png`。之后如果想让项目页更生动，可以继续添加设置页截图或演示 GIF。

## 计划

- 签名和公证发布包
- 更好的歌词源 fallback
- 可选 DMG 打包
- 自动更新

## License

MIT
