# SpeechToText

SpeechToText is a macOS speech-to-text app with a console-style interface for realtime dictation and push-to-talk capture.

SpeechToText 是一款 macOS 语音转文字应用，提供实时转写和按住说话两种模式，界面采用控制台风格。

## English

### Features

- Realtime transcription while you speak
- Press-and-hold dictation workflow
- AI console visual design with animated waveform, scanlines, and particles
- Follows macOS light and dark appearance automatically
- Save, copy, and clear transcript content
- Menu bar and app coordination support

### Requirements

- macOS
- Xcode
- Microphone permission
- Speech recognition permission

### Quick Start

1. Open `SpeechToText.xcodeproj` in Xcode
2. Select the `SpeechToText` scheme
3. Run the app
4. Allow microphone and speech recognition permissions when prompted

### Usage

#### Realtime Transcription

- Open the `Realtime` tab
- Click `Start Recording`
- Speak normally and watch the transcript update live
- Edit the text manually if needed
- Use `Clear`, `Copy`, and `Save` as needed

#### Push to Talk

- Open the `Push-to-talk` tab
- Press and hold the center microphone button
- Release to finish the segment and trigger recognition
- The recognized text is appended per segment
- Use `Clear`, `Copy`, and `Save` as needed

### Keyboard Shortcuts

- `Command + Shift + R` - Start or stop recording
- `Command + Shift + C` - Copy transcript
- `Command + Shift + K` - Clear transcript
- `Command + Shift + O` - Open the last saved location

### Language and Theme

- The app follows the system language
- The UI follows the system light/dark appearance automatically

### Permissions

The app needs the following permissions to work correctly:

- Microphone
- Speech Recognition

If transcription does not start, check `System Settings > Privacy & Security` and confirm both permissions are enabled.

### Troubleshooting

#### No recording starts

- Make sure microphone permission is granted
- Make sure speech recognition permission is granted
- Confirm dictation / speech recognition is available on the system

#### No text is recognized

- Check that the input device is working
- Speak clearly and stay close to the microphone
- Confirm the system speech service is available

#### Save fails

- Make sure there is transcript content to save
- Check disk access and available space

### Project Structure

- `SpeechToText/Views` - Main views and dashboard UI
- `SpeechToText/ViewModels` - View state and interaction logic
- `SpeechToText/Services` - Recording and recognition services
- `SpeechToText/Utilities` - Localization and helper utilities
- `SpeechToText/en.lproj` / `SpeechToText/zh-Hans.lproj` - Localization resources

### License

No license has been specified. All rights reserved.

## 中文

### 功能

- 边说边转写
- 按住说话识别
- AI 控制台视觉风格，包含动态波形、扫描线和粒子动效
- 自动跟随 macOS 深色和浅色外观
- 支持保存、复制、清空转写内容
- 支持菜单栏和应用协调

### 运行环境

- macOS
- Xcode
- 麦克风权限
- 语音识别权限

### 快速开始

1. 用 Xcode 打开 `SpeechToText.xcodeproj`
2. 选择 `SpeechToText` Scheme
3. 运行应用
4. 首次启动时允许麦克风和语音识别权限

### 使用说明

#### 实时转写

- 打开「实时转写」页
- 点击「开始录音」
- 正常说话，文本会实时更新
- 需要时可以手动编辑文本
- 可按需使用「清空」「复制」「保存」

#### 按住说话

- 打开「按住说话」页
- 按住中间的麦克风按钮说话
- 松开后结束当前分段并触发识别
- 识别结果会按分段累积
- 可按需使用「清空」「复制」「保存」

### 快捷键

- `Command + Shift + R` - 开始或停止录音
- `Command + Shift + C` - 复制转写内容
- `Command + Shift + K` - 清空转写内容
- `Command + Shift + O` - 打开最近保存位置

### 语言与主题

- 应用会跟随系统语言自动切换
- 界面会自动跟随系统深色 / 浅色外观

### 权限

应用需要以下权限才能正常工作：

- 麦克风
- 语音识别

如果无法开始转写，请在 `系统设置 > 隐私与安全性` 中确认这两项权限已开启。

### 常见问题

#### 无法开始录音

- 确认已授予麦克风权限
- 确认已授予语音识别权限
- 确认系统语音识别可用

#### 没有识别结果

- 检查输入设备是否正常
- 说话清晰并尽量靠近麦克风
- 确认系统语音服务可用

#### 保存失败

- 确认当前有可保存的转写内容
- 检查磁盘权限和剩余空间

### 项目结构

- `SpeechToText/Views` - 主界面与仪表盘 UI
- `SpeechToText/ViewModels` - 界面状态与交互逻辑
- `SpeechToText/Services` - 录音与识别服务
- `SpeechToText/Utilities` - 本地化与通用工具
- `SpeechToText/en.lproj` / `SpeechToText/zh-Hans.lproj` - 本地化资源

### 许可证

未指定许可证，默认保留所有权利。
