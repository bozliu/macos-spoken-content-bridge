# Rate Control

## 中文

macOS 的系统朗读速率保存在 `com.apple.universalaccess` 的 `spokenContentSpeakingRateForVoice` 里，而且是“按 voice 分开存储”的。

读取当前设置：

```bash
defaults read com.apple.universalaccess spokenContentSpeakingRateForVoice
```

给某个 voice 设置更慢的速率，示例：

```bash
defaults write com.apple.universalaccess spokenContentSpeakingRateForVoice -dict-add com.apple.siri.natural.Gordon -int 123
```

再读一次确认：

```bash
defaults read com.apple.universalaccess spokenContentSpeakingRateForVoice
```

注意：

- 换一个 voice 后，要给新的 voice 单独设置一次
- 这是系统朗读链的速率，不是某个单独 app 的速率

## English

macOS stores Spoken Content speed in `com.apple.universalaccess` under `spokenContentSpeakingRateForVoice`, keyed per voice.

Read the current values:

```bash
defaults read com.apple.universalaccess spokenContentSpeakingRateForVoice
```

Set a slower speed for one voice, for example:

```bash
defaults write com.apple.universalaccess spokenContentSpeakingRateForVoice -dict-add com.apple.siri.natural.Gordon -int 123
```

Notes:

- speed is stored per voice
- changing to another system voice requires another entry
- this affects the system Spoken Content pipeline, not just one app
