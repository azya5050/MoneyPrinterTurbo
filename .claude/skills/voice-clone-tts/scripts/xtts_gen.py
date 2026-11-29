"""XTTS-v2 voice-clone synthesis. Args: text_file refs(comma-separated) lang out.wav"""
import os
import sys

# The repo owner accepted the Coqui Public Model License (non-commercial) on 2026-11-29.
os.environ["COQUI_TOS_AGREED"] = "1"

import torch
from TTS.api import TTS

text_file, refs, lang, out = sys.argv[1:5]
torch.set_num_threads(os.cpu_count() or 4)
tts = TTS("tts_models/multilingual/multi-dataset/xtts_v2").to("cuda" if torch.cuda.is_available() else "cpu")
tts.tts_to_file(
    text=open(text_file, encoding="utf-8").read().strip(),
    speaker_wav=refs.split(","),
    language=lang,
    file_path=out,
    split_sentences=True,
)
print("done")
