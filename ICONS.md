# App Icons Documentation

This document lists all required icons for the Aperture app across different platforms.

## Icon Status

### ✅ Android
All required launcher icons are present in the following densities:
- `mipmap-mdpi/ic_launcher.png` (48x48)
- `mipmap-hdpi/ic_launcher.png` (72x72)
- `mipmap-xhdpi/ic_launcher.png` (96x96)
- `mipmap-xxhdpi/ic_launcher.png` (144x144)
- `mipmap-xxxhdpi/ic_launcher.png` (192x192)

**Location**: `android/app/src/main/res/mipmap-*/ic_launcher.png`

### ✅ Web
All required web icons are present:
- `Icon-192.png` (192x192) - Standard icon
- `Icon-512.png` (512x512) - Standard icon
- `Icon-maskable-192.png` (192x192) - Maskable icon
- `Icon-maskable-512.png` (512x512) - Maskable icon
- `favicon.png` - Browser favicon

**Location**: `web/icons/` and `web/favicon.png`

### ✅ Windows
Windows app icon is present:
- `app_icon.ico` - Windows application icon

**Location**: `windows/runner/resources/app_icon.ico`

### ✅ iOS
iOS platform is fully configured:
- All required app icons are present in `ios/Runner/Assets.xcassets/AppIcon.appiconset/`
- Icons configured for iPhone and iPad (all required sizes)
- App display name set to "Aperture" in `Info.plist`
- Bundle identifier: `com.example.aperture`
- Icon generation enabled in `pubspec.yaml`

## Icon Generation

If you need to regenerate icons, you can use the `flutter_launcher_icons` package:

1. Add a base icon image (1024x1024 PNG) to `assets/icon/app_icon.png`
2. Update `pubspec.yaml` with icon configuration
3. Run: `flutter pub run flutter_launcher_icons`

## Icon Requirements Summary

| Platform | Required Icons | Status |
|----------|----------------|--------|
| Android | 5 density variants | ✅ Complete |
| Web | 4 icons + favicon | ✅ Complete |
| Windows | 1 .ico file | ✅ Complete |
| iOS | All required sizes (iPhone + iPad) | ✅ Complete |

All currently supported platforms have their required icons properly configured.

