import json
import os
import sys
import time

import soundfile
import torch
from diffusers import StableAudioPipeline

MODEL = "/workspace/models/stable-audio-open-1.0"
NEGATIVE = "low quality, distorted, clipping, music, speech, voice, reverb, hiss"
SOUNDS = {
    "arrow_mail": ("a heavy arrow slams into a man in iron chain mail: one hard metal clank with a deep body thud, dry close recording, sound effect", 1.5, 6),
    "web": ("a giant spider shoots sticky webbing that stretches and tightens, wet fibrous stretching, dry close recording, sound effect", 2.0, 5),
    "wind": ("a sudden cold dark gust of wind rushes past, deep breathy whoosh, no melody, sound effect", 2.5, 5),
    "tail": ("a huge heavy reptile tail slams on the ground, one deep earth-shaking thud with dirt debris, sound effect", 2.0, 5),
    "whip": ("one crack of a huge heavy leather whip, deep swoosh then a loud crack, dry recording, sound effect", 1.5, 5),
    "kick": ("a boot kicks a man in a leather coat, one dull heavy thud, dry close recording, sound effect", 1.0, 4),
    "dismount": ("a rider climbs off a horse: saddle leather creaks, then two boots land on dirt, dry close recording, sound effect", 2.0, 4),
    "climb": ("hands and boots scrape on rock while climbing, small stones fall, dry close recording, sound effect", 2.0, 4),
}

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
pipe = StableAudioPipeline.from_pretrained(MODEL, torch_dtype=torch.float16, local_files_only=True).to("cuda")
log = {}
for name, (prompt, seconds, takes) in SOUNDS.items():
    for take in range(takes):
        seed = 200 + take
        audio = None
        for attempt in range(40):
            try:
                with torch.no_grad():
                    latents = pipe(prompt, negative_prompt=NEGATIVE, num_inference_steps=150, audio_end_in_s=seconds, guidance_scale=6.0,
                                   generator=torch.Generator("cuda").manual_seed(seed), output_type="latent").audios
                    rate = pipe.vae.sampling_rate
                    frames = int((seconds + 1.0) * rate / pipe.vae.hop_length) + 1
                    audio = pipe.vae.decode(latents[:, :, :frames]).sample[0, :, :int(seconds * rate)].T.float().cpu().numpy()
                break
            except torch.OutOfMemoryError:
                print("card full, waiting", name, take, flush=True)
            latents = None
            torch.cuda.empty_cache()
            time.sleep(30)
        if audio is None:
            sys.exit("the card stayed full")
        torch.cuda.empty_cache()
        peak = float(abs(audio).max())
        path = "%s_%d.wav" % (name, take + 1)
        soundfile.write(os.path.join(out, path), audio * (0.7 / max(peak, 1e-6)), pipe.vae.sampling_rate, subtype="FLOAT")
        log[path] = {"model": "stable-audio-open-1.0", "prompt": prompt, "negative": NEGATIVE, "seconds": seconds, "steps": 150, "guidance": 6.0, "seed": seed, "raw_peak": peak}
json.dump(log, open(os.path.join(out, "prompts.json"), "w"), indent=1)
