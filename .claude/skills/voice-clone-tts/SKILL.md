---
name: voice-clone-tts
description: Clone a voice from an uploaded audio file and read a given text in that voice (Turkish by default), producing an MP3. Use when the user uploads an mp3/wav and asks to "seslendir", "bu sesle oku", "voice this text with my voice", or similar voiceover / voice-clone requests for videos.
---

# Voice clone + voiceover

Input: a reference audio (the upload path) and the text. Output: one MP3 sent to the user.

## Steps

1. Save the text exactly as given to `$CLONE_TTS_WORK/text.txt` (default work dir `~/.cache/voice-clone-tts`).
   Fix obvious paste errors only (e.g. a missing first letter: "ıyametin" → "Kıyametin") and tell the user.
2. Run, in the background (first XTTS run downloads ~2 GB and takes ~15 min on 4 CPUs; later runs a few minutes):
   ```bash
   .claude/skills/voice-clone-tts/scripts/clone_tts.sh "<upload.mp3>" ~/.cache/voice-clone-tts/text.txt "<primary working dir>/<slug>.mp3" tr auto
   ```
   - `auto` uses ElevenLabs (`eleven_multilingual_v2`) when the proxy-injected key works, otherwise local XTTS-v2.
   - Other languages: pass the XTTS code (`en`, `ar`, `de`, ...) as the 4th arg.
3. Send the MP3 with `SendUserFile` (display `attach`), give its duration, and ask the user to listen
   (you cannot hear it; flag names/terms like "Buhârî" that may be mispronounced).

## Environment facts (already handled, don't re-diagnose)

- ElevenLabs key saved in the environment was rejected (`API key must start with 'sk_'`) on 2026-11-29.
  If the user wants ElevenLabs, they must replace the `api.elevenlabs.io` network secret (header `xi-api-key`)
  with a valid `sk_...` key in environment settings.
- `download.pytorch.org` is blocked → torch comes from PyPI (the script does this).
- Hugging Face hosts are allowed on the Default environment: huggingface.co, cdn-lfs.hf.co, cdn-lfs-us-1.hf.co,
  cas-bridge/cas-server/transfer.xethub.hf.co, us.aws.cdn.hf.co, cdn.hf.co. If a new HF CDN host is refused,
  add it with `update_environment`.
- XTTS-v2 is under the Coqui Public Model License (non-commercial). The user accepted it on 2026-11-29;
  remind them once that monetized videos should use ElevenLabs instead.
- Only clone voices the user owns or has permission to use.
