# Bob Example

## 中文

这个仓库带了一个 Bob 示例插件，路径在 [examples/bob/SpokenContentBridge.bobplugin](../examples/bob/SpokenContentBridge.bobplugin)。

安装方式：

```bash
cd examples/bob
./install.sh
```

脚本会：

- 构建 bridge 二进制
- 安装到 `~/Library/Application Support/dev.spokencontent.bridge`
- 注册 `~/Library/LaunchAgents/dev.spokencontent.bridge.launcher.plist`
- 把示例插件同步到 Bob 的已安装插件目录

说明：

- 这个示例插件仍然调用 `/v1/synthesize`
- `preferredvoice.*` 和 `rate.*` 这些字段在系统模式下会被忽略
- 真正发声的是 macOS `阅读与朗读`，不是 Bob 自己的音频播放器

## English

This repo includes a Bob example plugin at [examples/bob/SpokenContentBridge.bobplugin](../examples/bob/SpokenContentBridge.bobplugin).

Install it with:

```bash
cd examples/bob
./install.sh
```

The script:

- builds the bridge binaries
- installs them into `~/Library/Application Support/dev.spokencontent.bridge`
- registers `~/Library/LaunchAgents/dev.spokencontent.bridge.launcher.plist`
- syncs the example plugin into Bob's installed plugin directory

Notes:

- the example plugin still calls `/v1/synthesize`
- `preferredvoice.*` and `rate.*` are ignored in system mode
- the audible speech comes from macOS Spoken Content, not from Bob's own audio player
