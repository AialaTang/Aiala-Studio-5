# Aiala Studio 5

把一年的照片整理成 12 张月图和一张年度拼贴。选一个年份，读取「照片」里的收藏，或手动导入照片。先看三款推荐，再换掉不喜欢的照片，调整字体、颜色和裁切。

**[下载 Mac 版 5.0](https://github.com/AialaTang/Aiala-Studio-5/releases/download/v5.0/AialaStudio5-Mac.zip)** · [使用说明](开始使用.txt) · [源代码](Yearbook5/)

适用于 Apple 芯片的 Mac，需 macOS 14 或更高版本。下载包使用本地签名，未经 Apple 公证。如果 macOS 拦截，建议按下方步骤从源码构建。

![同一组演示照片的原稿和三款变化](Aiala-Variations.jpg)

## 第一次使用

1. 解压后打开 Aiala Studio 5，选择「用 36 张合成样片试排」，无需授予相册权限。
2. 换用自己的照片时，每月最多保留 20 张候选、选用 9 张。点备选照片，再点要替换的那张。
3. 从 18 款月图和 12 款年图中选一种。点击「喜欢这款，再生成三版」可比较不同构图、字体和配色。
4. 选择「保存此图」或「逐月导出」。默认输出 2400 × 3200 的 JPG，也支持 PNG 和其他画幅。

照片在 Mac 上处理。尚未下载的 iCloud 照片需要系统先取回。草稿包含原图副本，请保存在私人文件夹中。示例照片由 AI 合成，日期和分类仅用于演示。

## 从源码构建

安装 Xcode 或带有 Swift 编译器和 macOS SDK 的 Command Line Tools。在仓库根目录运行以下命令。

```sh
zsh Yearbook5/build.sh
zsh Yearbook5/test.sh
```

应用会生成在 `Aiala-v5/Aiala Studio 5.app`。测试使用内置样片，无需读取个人相册。详见 [开发说明](Yearbook5/README.md)。
