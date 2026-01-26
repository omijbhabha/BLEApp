# BLE Meme Soundboard - Audio Assets

This directory should contain the following meme audio clips in AAC (.m4a) format:

## Required Audio Files

1. **vine_boom.m4a** - Classic Vine boom sound effect (💥)
2. **bruh.m4a** - Bruh sound effect (😑)
3. **airhorn.m4a** - Air horn sound effect (📢)

## Audio Specifications

- **Format**: AAC (.m4a)
- **Channels**: Mono
- **Bitrate**: 16-32 kbps
- **Duration**: 5-7 seconds
- **Sample Rate**: 44.1 kHz or 22.05 kHz recommended

## How to Add Audio Files

1. Download or create meme audio clips matching the above specifications
2. Convert to AAC (.m4a) format if needed using tools like:
   - FFmpeg: `ffmpeg -i input.mp3 -c:a aac -b:a 24k -ac 1 output.m4a`
   - Audacity (export as M4A/AAC)
   - Online converters
3. Place the files in this directory with the exact names listed above

## Testing Without Real Audio Files

For initial testing, you can create dummy files:
- The app will load these files as binary data
- Even silent or very short clips will work for BLE protocol testing
- You can use any short audio file renamed to match the expected names

## Finding Meme Sounds

Popular sources:
- MyInstants.com
- SoundBible.com
- Freesound.org
- YouTube (with proper conversion and rights)

Remember to respect copyright and usage rights when sourcing audio files.
