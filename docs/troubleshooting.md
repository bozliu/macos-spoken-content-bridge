# Troubleshooting

## 中文

### 点了喇叭没声音

- 先确认系统自己的 `阅读与朗读` 在别的 app 里能正常说话
- 确认 launcher 已启动：`curl http://127.0.0.1:57990/v1/state`
- 看 helper 日志：
  - `~/Library/Application Support/dev.spokencontent.bridge/logs/helper.stderr.log`
  - `~/Library/Application Support/dev.spokencontent.bridge/logs/launcher.stderr.log`

### Bob 没报错，但播放器显示的是静音 mp3

这是预期行为。静音 `mp3` 只是为了满足像 Bob 这种宿主必须拿到音频 URL 的要求；真正的发声来自系统朗读链。

### 改了设置但 Bob 还在用旧行为

彻底退出 Bob 后再打开一次。Bob 对插件文件和播放器状态可能会有缓存。

## English

### No sound after triggering speech

- first confirm macOS Spoken Content works from another app
- confirm the launcher is up: `curl http://127.0.0.1:57990/v1/state`
- inspect logs:
  - `~/Library/Application Support/dev.spokencontent.bridge/logs/helper.stderr.log`
  - `~/Library/Application Support/dev.spokencontent.bridge/logs/launcher.stderr.log`

### Bob shows an mp3 but the real voice is not from Bob

That is expected. The silent `mp3` only satisfies Bob's audio interface. The audible speech comes from macOS Spoken Content.

### Bob still behaves like an older plugin

Fully quit and reopen Bob so it reloads the example plugin and clears stale player state.
