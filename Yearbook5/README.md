# Aiala Studio 5

原生 SwiftUI / AppKit 应用，面向 Apple Silicon、macOS 14 及以上。使用系统 SDK 和系统字体。无需联网安装第三方框架。请将 Yearbook5 文件夹完整解压到可写目录，保留目录名。编译需要带 Swift 编译器和 macOS SDK 的 Xcode 或 Command Line Tools。

在 Yearbook5 内运行以下命令。

```sh
zsh build.sh
zsh test.sh
```

生成的应用放在同级 Aiala-v5 文件夹。build.sh 使用本地签名。要重新导出 30 款总览和示例，请在单独的源代码副本下执行 `zsh test.sh --examples`，它会更新同级 Aiala-v5 的同名样图。测试只读取随附的 36 张合成图片，使用虚构日历和人工示范分类，无需个人相册。

- main.swift 提供首页、系统选片器与复选页。
- Photos.swift 读取图片、EXIF，进行 Vision 识别、去重与均衡选片。
- Session.swift 管理导入、草稿与版本历史。
- Design.swift、Monthly.swift、Annual.swift 定义图层、裁切和 30 种构图。
- Draw.swift 从原片渲染并编码，Studio.swift 负责编辑器界面和批量输出。
- Sample.json 是内置演示素材，Studio.icns 是应用图标。Tests/Icon.swift 可用于重新生成图标。
- 测试脚本验证图片编码、草稿往返、原片缺失、日期分组、变体保留选片等。部分主机可能无法直接在命令行启用 HEIC 编码或 Vision 服务，此时以运行应用后的实际导入为准。
