# Lumio

**Lumio** is a mobile AI image creation studio built with Flutter. It connects directly to your local ComfyUI workflow server via a lightweight FastAPI bridge, giving you high-performance on-device image generation with local hardware acceleration.

---

## ✨ Features

- **Local AI Workflows (ComfyUI & Diffusers)**:
  - **MOSS Image**: Ultra-fast **8-step LoRA** generation (`moss_dnd_8step_lora`) or 25-step standard mode.
  - **Fibo2 Image** (FIBO 2.0): High-detail 25-step image synthesis.
  - **Qwen Image**: Versatile 25-step generation.
- **Calm generation view**: a softly glowing placeholder framed to the target aspect ratio (`1:1`, `9:16`, `16:9`), a shimmering "Creating image" title and live step progress. You can leave the screen; a progress tile shows in the Library and the image opens when ready.
- **Real-Time Step Updates**: Server-Sent Events (SSE) stream progress and intermediate states directly from ComfyUI to the mobile UI.
- **Local Gallery**: Search, filter by model, inspect, and export generated artworks to your phone's photo library.
- **Modern Design**: Deep forest-green surfaces (`#09120F`), glowing orange accents (`#FF5C00`), and clean responsive layouts.

---

## 🚀 Getting Started

### Prerequisites

1. Ensure the Python FastAPI backend is running with local ComfyUI:
   ```bash
   cd D:\DevelopmentSide\AI-projects\sana-ai-image
   python -m uvicorn api:app --host 0.0.0.0 --port 8000
   ```
2. Verify that your phone and computer are on the same local Wi-Fi network.

### Run on Device

```bash
flutter run
```

Then open **Settings → Server** in the app, enter your computer's local address (for example `http://192.168.1.10:8000`) and tap **Save & test connection**. The address is remembered.

Optionally bake in a default address at build time (a saved address in Settings still takes priority):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.29.196:8000
```

### Build Release APK

```bash
flutter build apk --dart-define=API_BASE_URL=http://192.168.29.196:8000
```

The compiled APK will be at:
`build/app/outputs/flutter-apk/app-release.apk`

Install directly via ADB:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

---

## 🛠️ Project Structure

```
lib/
├── data/              # Curated prompt templates
├── models/            # AI models, aspect ratios, job fields, prompt templates
├── services/          # Lumio API client (HTTP + SSE) and on-device history storage
├── state/             # LumioController: the single source of app state
├── screens/
│   ├── create_screen.dart        # Home dashboard with model selector and hero banner
│   ├── generate_screen.dart      # Generation workspace with aspect ratios and live loader
│   ├── library_screen.dart       # Local image gallery and filtering
│   ├── image_detail_screen.dart  # Full-screen image viewer and save actions
│   └── settings_screen.dart      # Server address, model status and storage controls
├── theme/             # Design tokens and Material component themes
└── widgets/           # Shared UI kit (ui.dart), loader, logo, thumbnails, image tiles
```

---

## 📄 License

MIT
