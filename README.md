# Memora Video Maker

Memora Video Maker is a Flutter-based photo slideshow video maker app that allows users to create beautiful videos using images, music, transitions, stickers, overlays, text, filters, and export settings.

The app is designed to provide a smooth and simple video creation experience with multiple editing tools in one place.

## Features

- Select multiple photos from gallery
- Arrange and manage photo sequence
- Add background music
- Trim audio for video duration
- Apply transitions between images
- Add stickers and text overlays
- Use frames, patterns, and light leak overlays
- Adjust speed control
- Choose aspect ratio and resolution
- Preview video before export
- Export and save final video
- View exported videos inside the app
- Save and manage projects locally

## Tech Stack

- **Flutter**
- **Dart**
- **Hive** for local storage
- **Provider** for state management
- **FFmpeg Kit** for video generation/export
- **Image Picker**
- **File Picker**
- **Path Provider**
- **Video Player**
- **Share Plus**
- **Permission Handler**

## Project Structure

```bash
lib/
│
├── core/
│   ├── constants/
│   ├── helpers/
│   ├── services/
│   ├── storage/
│   └── theme/
│
├── features/
│   ├── editor_tools/
│   ├── export/
│   ├── home/
│   ├── models/
│   ├── music/
│   ├── preview/
│   ├── project_editor/
│   ├── projects/
│   ├── settings/
│   └── splash/
│
└── main.dart


## Author

**Abhay Pratap Singh**  
Flutter Developer  

- GitHub: https://github.com/AbhayRaaj1
