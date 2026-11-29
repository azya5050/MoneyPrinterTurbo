#!/usr/bin/env bash
# Usage: clone_tts.sh <reference_audio> <text_file> <output.mp3> [language=tr] [engine=auto|elevenlabs|xtts]
set -euo pipefail
REF="$1"; TEXT="$2"; OUT="$3"; LANG_CODE="${4:-tr}"; ENGINE="${5:-auto}"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${CLONE_TTS_WORK:-$HOME/.cache/voice-clone-tts}"
mkdir -p "$WORK" "$(dirname "$OUT")"

dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$REF"); dur=${dur%.*}

elevenlabs_ok() {
  ! curl -s https://api.elevenlabs.io/v1/user -H "xi-api-key: sk_proxy_injected" | grep -q '"invalid_api_key\|authentication_error'
}

run_elevenlabs() {
  echo "[voice-clone-tts] engine: ElevenLabs"
  local vid
  vid=$(curl -sf -X POST https://api.elevenlabs.io/v1/voices/add -H "xi-api-key: sk_proxy_injected" \
        --form-string "name=voice-clone-tts $(date +%s)" -F "files=@$REF;type=audio/mpeg" \
        | python3 -I -c 'import sys,json;print(json.load(sys.stdin)["voice_id"])')
  python3 -I -c 'import json,sys;print(json.dumps({"text":open(sys.argv[1],encoding="utf-8").read().strip(),"model_id":"eleven_multilingual_v2"}))' "$TEXT" > "$WORK/req.json"
  curl -sf -X POST "https://api.elevenlabs.io/v1/text-to-speech/$vid?output_format=mp3_44100_192" \
       -H "xi-api-key: sk_proxy_injected" -H "Content-Type: application/json" --data @"$WORK/req.json" -o "$OUT"
  curl -s -X DELETE "https://api.elevenlabs.io/v1/voices/$vid" -H "xi-api-key: sk_proxy_injected" >/dev/null || true
}

run_xtts() {
  echo "[voice-clone-tts] engine: XTTS-v2 (local CPU, CPML non-commercial licence)"
  if [ ! -x "$WORK/.venv/bin/python" ] || ! "$WORK/.venv/bin/python" -c "import TTS" 2>/dev/null; then
    uv venv -q -p 3.11 "$WORK/.venv"
    # download.pytorch.org is blocked here: take torch from PyPI.
    VIRTUAL_ENV="$WORK/.venv" uv pip install -q torch==2.5.1 torchaudio==2.5.1 "coqui-tts[languages]" "transformers<4.50"
  fi
  # Two reference clips: 25 s from 0:05 and 20 s from the middle (skips intros/music).
  local s1=5 s2=$(( dur / 2 )); [ "$dur" -lt 35 ] && s1=0
  ffmpeg -loglevel error -y -ss "$s1" -t 25 -i "$REF" -ac 1 -ar 22050 "$WORK/ref1.wav"
  refs="$WORK/ref1.wav"
  if [ "$dur" -ge 60 ]; then
    ffmpeg -loglevel error -y -ss "$s2" -t 20 -i "$REF" -ac 1 -ar 22050 "$WORK/ref2.wav"; refs="$refs,$WORK/ref2.wav"
  fi
  (cd / && "$WORK/.venv/bin/python" -I "$HERE/xtts_gen.py" "$TEXT" "$refs" "$LANG_CODE" "$WORK/out.wav")
  ffmpeg -loglevel error -y -i "$WORK/out.wav" -codec:a libmp3lame -b:a 192k "$OUT"
}

case "$ENGINE" in
  elevenlabs) run_elevenlabs ;;
  xtts) run_xtts ;;
  auto) if elevenlabs_ok; then run_elevenlabs; else echo "[voice-clone-tts] ElevenLabs key rejected, falling back to XTTS"; run_xtts; fi ;;
esac
echo "[voice-clone-tts] wrote $OUT ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT") s)"
