# macOS Spoken Content Bridge

[中文](#中文) | [English](#english)

## 中文

`macOS Spoken Content Bridge` 是一个通用桥接方法，用来把第三方应用的“朗读”入口接到 macOS 自带的 `阅读与朗读 / Spoken Content` 系统语音链。

这个仓库重点解决两件事：

- 第三方应用怎么复用系统朗读声音，而不是落回公开 TTS API 的老声音
- 怎么按 voice 调整系统朗读速率，而不是只改应用自己的速率参数

### 它怎么工作

- `spoken-content-bridge-launcher` 负责常驻、拉起 helper、暴露固定 discovery 端口
- `spoken-content-bridge-helper` 提供一个很小的本地 HTTP API
- helper 内部不是自己合成真正语音，而是通过 `NSTextView.startSpeaking(nil)` 触发 macOS 系统朗读链
- 对像 Bob 这种“必须拿到音频 URL 才肯继续”的宿主，helper 会返回一个静音占位 `mp3`，真正发声仍来自系统朗读

### 快速开始

```bash
swift build -c release
.build/release/spoken-content-bridge-launcher
```

另开一个终端读取状态：

```bash
curl http://127.0.0.1:57990/v1/state
```

拿到 `token` 后触发朗读：

```bash
curl -X POST "http://127.0.0.1:<helper-port>/v1/speak" \
  -H "Content-Type: application/json" \
  -H "X-Spoken-Content-Bridge-Token: <token>" \
  -d '{"text":"Hello world","language":"en-US"}'
```

### API

- `GET /v1/state`
  - launcher 返回 `{ port, token, pid, startedAt, provider, engine }`
- `GET /v1/health`
  - helper 返回 `{ ok, provider, engine }`
- `POST /v1/speak`
  - 入参：`{ text, language, voiceId?, rate? }`
  - 出参：`{ ok, audioFormat, audioURL, voiceId, voiceName, language, rate }`
- `POST /v1/synthesize`
  - 兼容像 Bob 这样的宿主，行为与 `/v1/speak` 一致

### 文档

- [原理说明](./docs/how-it-works.md)
- [语速控制](./docs/rate-control.md)
- [Bob 示例](./docs/bob-example.md)
- [故障排查](./docs/troubleshooting.md)

## English

`macOS Spoken Content Bridge` is a local bridge that lets third-party apps trigger the same macOS `Spoken Content` pipeline used by the system reading features.

This repo focuses on two practical problems:

- how to reuse system spoken-content voices instead of older public TTS voices
- how to control speed per system voice instead of relying on app-local rate sliders

### How it works

- `spoken-content-bridge-launcher` is a lightweight bootstrap process
- `spoken-content-bridge-helper` exposes a local HTTP API
- the helper triggers speech through `NSTextView.startSpeaking(nil)`
- for hosts that require an audio URL, the helper returns a silent placeholder `mp3`; the real audio still comes from macOS Spoken Content

### Quick start

```bash
swift build -c release
.build/release/spoken-content-bridge-launcher
```

In another terminal:

```bash
curl http://127.0.0.1:57990/v1/state
```

Then call the helper:

```bash
curl -X POST "http://127.0.0.1:<helper-port>/v1/speak" \
  -H "Content-Type: application/json" \
  -H "X-Spoken-Content-Bridge-Token: <token>" \
  -d '{"text":"Hello world","language":"en-US"}'
```

### Documentation

- [How it works](./docs/how-it-works.md)
- [Rate control](./docs/rate-control.md)
- [Bob example](./docs/bob-example.md)
- [Troubleshooting](./docs/troubleshooting.md)
