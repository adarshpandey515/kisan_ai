# CropAI

A comprehensive Flutter application for farmers that provides AI-powered crop analysis, market insights, weather information, and smart farming tools.

## Overview

CropAI (branded as KisanAI) is a cross-platform mobile and web application designed to help farmers make informed decisions through:

- **AI-Powered Crop Detection**: Real-time crop analysis using PyTorch Lite models
- **Market Data Integration**: Real-time market prices and trends for agricultural commodities
- **Weather Information**: Detailed weather forecasts and alerts
- **Smart Chat Assistant**: AI-powered chat support for farming queries
- **Multi-language Support**: Support for multiple languages to serve diverse farming communities
- **Voice Integration**: Text-to-speech and speech-to-text capabilities for accessibility

## Features

### 📱 Core Features

- **Home Screen**: Dashboard with quick access to all features and personalized insights
- **Detection Screen**: AI-powered crop/disease detection using device camera
- **Market Screen**: Real-time market data and price trends for agricultural products
- **Weather Screen**: Weather forecasts and agricultural weather alerts
- **Chat Screen**: Interactive AI assistant for farming advice and queries
- **Tools Screen**: Utility tools for farmers (calculations, conversions, etc.)
- **Settings**: Farmer profile management and app preferences

### 🌐 Multi-Platform Support

- Android
- iOS
- Web
- Windows
- Linux
- macOS

### 🎯 Key Technologies

- **Machine Learning**: PyTorch Lite for on-device model inference
- **Image Processing**: Camera integration and image picking for crop analysis
- **Text-to-Speech**: Flutter TTS for accessibility
- **Speech Recognition**: Speech-to-text for voice commands
- **Data Visualization**: FL Chart for market trends and analytics
- **Localization**: Multi-language support using intl package
- **State Management**: Provider for reactive app state

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── app.dart                  # App configuration and routing
├── screens/                  # UI screens
│   ├── home_screen.dart
│   ├── detection_screen.dart
│   ├── market_screen.dart
│   ├── weather_screen.dart
│   ├── chat_screen.dart
│   ├── tools_screen.dart
│   └── root_shell.dart       # Navigation shell
├── services/                 # Business logic and API integrations
│   ├── market_data_service.dart
│   ├── market_data_translator.dart
│   ├── farmer_settings_service.dart
│   └── language_provider.dart
├── widgets/                  # Reusable UI components
├── utils/                    # Utility functions and helpers
├── theme/                    # App theming and styling
└── l10n/                     # Localization files

assets/
├── models/                   # PyTorch Lite models
│   ├── best_15_student_mobile.ptl
│   ├── best_15_teacher_mobile.ptl
│   └── model_manifest.json
├── data/
│   └── labels.txt           # Model labels for classification
└── images/                   # App images and icons
```

## Prerequisites

- Flutter SDK: ^3.11.0 or higher
- Dart SDK: Latest stable version
- Android SDK (for Android development)
- Xcode (for iOS/macOS development)
- For the PyTorch models to work properly, ensure device has sufficient storage

## Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd cropai
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Environment Setup

Create a `.env` file in the root directory (if required by `flutter_dotenv`):

```env
# Add your configuration here
API_BASE_URL=https://your-api-endpoint.com
```

### 4. Run the App

#### Android
```bash
flutter run -d android
```

#### iOS
```bash
flutter run -d iphone
```

#### Web
```bash
flutter run -d web
```

#### Desktop (Windows/Linux/macOS)
```bash
flutter run -d windows   # or linux, macos
```

### 5. Build for Production

#### Android APK
```bash
flutter build apk --release
```

#### iOS
```bash
flutter build ios --release
```

#### Web
```bash
flutter build web --release
```

#### Desktop
```bash
flutter build windows --release   # or linux, macos
```

## Dependencies

### Key Packages

| Package | Purpose |
|---------|---------|
| `pytorch_lite` | On-device ML inference for crop detection |
| `image_picker` | Camera and photo library access |
| `speech_to_text` | Voice input for accessibility |
| `flutter_tts` | Text-to-speech output |
| `fl_chart` | Data visualization for market trends |
| `http` | API communication for market data |
| `provider` | State management |
| `intl` | Internationalization and localization |
| `shared_preferences` | Local data persistence |
| `google_fonts` | Custom typography |

See [pubspec.yaml](pubspec.yaml) for complete dependency list.

## Machine Learning Models

The app includes multiple pre-trained PyTorch Lite models for crop analysis:

- `best_15_student_mobile.ptl` - Lightweight neural network for crop/disease classification
- `best_15_teacher_mobile.ptl` - More accurate model for detailed analysis
- `best_fc_teacher_reduced_mobile.ptl` - Optimized version for faster inference

Model predictions are mapped using the labels in `assets/data/labels.txt`.

## Localization

The app supports multiple languages. Localization strings are managed through:
- `l10n.yaml` - Localization configuration
- `lib/l10n/` - Localization resource files

To add a new language:
1. Add the language code to `l10n.yaml`
2. Generate localization files: `flutter gen-l10n`

## Platform-Specific Notes

### Android
- Requires API level 24 or higher
- Permissions required: CAMERA, READ_EXTERNAL_STORAGE, INTERNET
- Built with Gradle and supports AndroidX

### iOS
- Requires iOS 12.0 or higher
- Permissions required: Camera, Photo Library, Microphone
- Supports both iPhone and iPad

### Web
- Optimized for responsive design
- Reduced ML model sizes for faster downloads
- Local storage for user preferences

### Desktop (Windows/Linux/macOS)
- Full feature support
- Native file system integration
- Platform-specific theming

## API Integration

The app integrates with several external services for:

- **Market Data**: Real-time commodity prices and trends
- **Weather**: Current weather and forecasts
- **Chat/AI**: Backend AI service for farming queries

API endpoints are configured in the services layer. See `lib/services/` for implementation details.

## Testing

Run tests with:

```bash
flutter test
```

Python test files (`test_hf_inference.py`, `try.py`) are available for model validation.

## Performance Optimization

- Models are loaded once and cached in memory
- Images are optimized before inference
- Market data is cached locally with refresh intervals
- UI uses efficient state management to minimize rebuilds

## Troubleshooting

### App crashes on startup
- Ensure Flutter SDK is properly installed
- Run `flutter clean` and `flutter pub get`
- Check that all required gradle/cocoapods dependencies are resolved

### Models not loading
- Verify model files exist in `assets/models/`
- Check `model_manifest.json` for correct model references
- Ensure `labels.txt` exists for label mapping

### Permission issues
- For Android: Check manifest permissions in `android/app/src/AndroidManifest.xml`
- For iOS: Verify Info.plist permissions
- For web: May be limited by browser sandbox

### Performance issues
- Reduce image resolution for processing
- Use the lighter student model for faster inference
- Clear app cache and local storage

## Contributing

Contributions are welcome! Please ensure code follows Flutter best practices and includes appropriate tests.

## License

This project's license information would go here.

## Support

For issues, questions, or feature requests, please reach out to the development team.

## Future Enhancements

- Enhanced disease detection with multiple model variants
- Real-time collaborative farm management
- Advanced predictive analytics for crop yields
- Integration with IoT agricultural devices
- Offline-first architecture improvements
- Advanced market prediction models
# kisanAI
