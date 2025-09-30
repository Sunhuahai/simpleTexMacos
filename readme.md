# SimpleTex OCR

A lightweight macOS menu bar app for mathematical formula OCR using SimpleTex API.

## Features

- **Quick Screenshot**: Global hotkey (⌃⌥⌘Q) for instant formula capture
- **Smart Recognition**: AI-powered formula recognition via SimpleTex API
- **Seamless Workflow**: Auto-copy results to clipboard
- **Menu Bar Integration**: Minimal design, always accessible
- **Customizable**: Configure API settings and preferences

## Requirements

- macOS 13.0+
- Xcode 15.0+
- Swift 5.0+
- SimpleTex API key

## Quick Start

1. Clone the repository
2. Open `SimpleTexOCR.xcodeproj` in Xcode
3. Build and run the project
4. Configure your SimpleTex API key in preferences
5. Use ⌃⌥⌘Q to capture formulas

## Project Structure

```
SimpleTexOCR/
├── AppDelegate.swift          # App lifecycle management
├── StatusView.swift           # Menu bar interface
├── PreferencesView.swift      # Settings interface
├── ScreenshotManager.swift    # Screenshot capture logic
├── SimpleTexAPI.swift         # API client implementation
├── Assets.xcassets/           # App icons and resources
└── Base.lproj/                # Interface Builder files
```

## Key Components

- **ScreenshotManager**: Handles screen capture and selection overlay
- **SimpleTexAPI**: Manages API communication with error handling
- **StatusView**: Provides menu bar interface and user interactions
- **PreferencesView**: API configuration and app settings

## Build & Deploy

The project includes automated build scripts:
- `build.sh`: Development and release builds
- `create_dmg.sh`: DMG packaging for distribution

## Technical Highlights

- **Architecture**: MVVM pattern with modular design
- **Performance**: Asynchronous processing, <50MB memory usage
- **Security**: Local image processing, HTTPS API communication
- **User Experience**: Native SwiftUI, responsive interface

## License

This project is provided as-is for educational and personal use.