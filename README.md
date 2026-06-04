# SpeechToText

macOS speech-to-text app with a console-style interface for realtime dictation and push-to-talk capture.

一款 macOS 语音转文字应用，提供实时转写和按住说话两种模式，界面采用 AI 控制台风格，并支持中英文与系统主题自适应。

## Preview

Screenshots can be added under a `docs/` folder later, for example:

- `docs/realtime.png`
- `docs/push-to-talk.png`

## Features

- Realtime transcription while you speak
- Press-and-hold dictation workflow
- AI console visual design with animated waveform, scanlines, and particles
- Chinese and English localization
- Follows macOS light and dark appearance automatically
- Save, copy, and clear transcript content
- Menu bar / app coordination support

## Requirements

- macOS
- Xcode
- Microphone permission
- Speech recognition permission

## Quick Start

1. Open `SpeechToText.xcodeproj` in Xcode
2. Select the `SpeechToText` scheme
3. Run the app
4. Allow microphone and speech recognition permissions when prompted

## Usage

### Realtime Transcription

- Open the `Realtime` tab
- Click `Start Recording`
- Speak normally and watch the transcript update live
- You can manually edit the text at any time
- Use `Clear`, `Copy`, and `Save` as needed

### Push to Talk

- Open the `Push-to-talk` tab
- Press and hold the center microphone button
- Release to finish the segment and trigger recognition
- The recognized text is appended per segment
- Use `Clear`, `Copy`, and `Save` as needed

## Keyboard Shortcuts

- `Command + Shift + R` - Start / stop recording
- `Command + Shift + C` - Copy transcript
- `Command + Shift + K` - Clear transcript
- `Command + Shift + O` - Open the last saved location

## Language and Theme

- The app switches between Chinese and English based on the system language
- The UI follows the system light/dark appearance automatically

## Permissions

The app needs the following permissions to work correctly:

- Microphone
- Speech Recognition

If transcription does not start, check `System Settings > Privacy & Security` and confirm both permissions are enabled.

## Troubleshooting

### No recording starts

- Make sure microphone permission is granted
- Make sure speech recognition permission is granted
- Confirm dictation / speech recognition is available on the system

### No text is recognized

- Check that the input device is working
- Speak clearly and stay close to the microphone
- Confirm the system speech service is available

### Save fails

- Make sure there is transcript content to save
- Check disk access and available space

## Project Structure

- `SpeechToText/Views` - Main views and dashboard UI
- `SpeechToText/ViewModels` - View state and interaction logic
- `SpeechToText/Services` - Recording and recognition services
- `SpeechToText/Utilities` - Localization and helper utilities
- `SpeechToText/en.lproj` / `SpeechToText/zh-Hans.lproj` - Localization resources

## License

No license has been specified. All rights reserved.
