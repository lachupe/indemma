import json
import os
import sys

import soundfile
import torch
from diffusers import StableAudioPipeline

MODEL = "/workspace/models/stable-audio-open-1.0"
NEGATIVE = "low quality, music, speech, voice, reverb, hiss"
SOUNDS = {
    "arrow_body": ("a single arrow hitting a body: a short heavy dull thud into flesh and thick leather, dry close recording, sound effect", 1.5, 6),
    "arrow_flight_body": ("an arrow whistles past and strikes flesh with a dull thump, dry close recording, sound effect", 2.0, 5),
    "arrow_armour": ("a single arrow glancing off iron chain mail armour, short dull metallic clink and thud, dry recording, sound effect", 1.5, 4),
    "stable": ("inside a quiet wooden stable: horses chewing hay, a soft snort, a hoof shifting on straw, close recording, ambience", 20.0, 3),
}

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
pipe = StableAudioPipeline.from_pretrained(MODEL, torch_dtype=torch.float16, local_files_only=True).to("cuda")
log = {}
for name, (prompt, seconds, takes) in SOUNDS.items():
    for take in range(takes):
        seed = 100 + take
        audio = pipe(prompt, negative_prompt=NEGATIVE, num_inference_steps=120, audio_end_in_s=seconds, guidance_scale=7.0,
                     generator=torch.Generator("cuda").manual_seed(seed)).audios[0]
        path = "%s_%d.wav" % (name, take + 1)
        soundfile.write(os.path.join(out, path), audio.T.float().cpu().numpy(), pipe.vae.sampling_rate)
        log[path] = {"model": "stable-audio-open-1.0", "prompt": prompt, "negative": NEGATIVE, "seconds": seconds, "steps": 120, "seed": seed}
json.dump(log, open(os.path.join(out, "prompts.json"), "w"), indent=1)
