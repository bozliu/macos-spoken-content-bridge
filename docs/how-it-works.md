# How It Works

## 中文

很多第三方应用调用的是公开 TTS API，但 macOS `阅读与朗读 / Spoken Content` 实际使用的语音链路并不总是和公开 API 暴露的 voice 一致。结果通常是：

- 系统快捷键听起来更自然
- 第三方应用却只能拿到较老或较少的 voice

这个仓库采用的办法不是去枚举私有 voice ID，而是直接进入系统朗读入口：

- 在 helper 进程里创建一个极小的 `NSTextView`
- 将待朗读文本写入并选中
- 调用 `startSpeaking(nil)`

这样做的重点是“复用系统朗读链”，而不是自己重新实现一套 TTS。

## English

Many third-party apps only use public TTS APIs, while macOS `Spoken Content` often sounds different because it follows a separate system reading path.

This bridge avoids chasing private voice identifiers. Instead, it:

- creates a tiny `NSTextView`
- injects the text to read
- calls `startSpeaking(nil)`

The goal is to reuse the system reading pipeline rather than rebuild speech synthesis inside the app.
