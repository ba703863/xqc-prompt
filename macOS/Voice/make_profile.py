"""Generate a short synthetic reference from the unofficial enlyth/baj-tts model.

Only needed at installation. The companion itself never loads a Torch checkpoint.
"""
import hashlib
from pathlib import Path
import sys

import numpy as np
from scipy.io.wavfile import write
import torch
from TTS.config import load_config
from TTS.tts.models.vits import Vits
from TTS.tts.utils.text.characters import IPAPhonemes
from TTS.tts.utils.text.tokenizer import TTSTokenizer

TRANSCRIPT = ("Wait, wait, wait. Chat, are you seeing this? What is this guy doing? "
              "Bro, you have one job, just read what I wrote.")
# Fixed en-US phonemes for the above line. No external phonemizer is needed.
PHONES = ("wˈeɪt, wˈeɪt, wˈeɪt. tʃˈæt, ɑːɹ juː sˈiːɪŋ ðˈɪs? wˌʌt ɪz ðɪs ɡˈaɪ dˈuːɪŋ? "
          "bɹˈoʊ, juː hæv wˈʌn dʒˈɑːb, dʒˈʌst ɹˈiːd wʌt aɪ ɹˈoʊt.")


def verified(file, digest):
    with file.open("rb") as data:
        if hashlib.file_digest(data, "sha256").hexdigest() != digest:
            raise RuntimeError("Unexpected model checksum")
    return str(file)


def create(source, destination):
    torch.set_num_threads(5)
    config = load_config(verified(source / "config.json",
        "ad79b22304f60357e9e6eea106dd7ec33603478376137c5b9c0c73ed40be46ae"))
    weights = verified(source / "xqc.pth",
        "73312d4f983614ae2a520aea1c6dab0b298ac9fa21df0817167b6fd487dc9523")
    characters, config = IPAPhonemes.init_from_config(config)
    tokenizer = TTSTokenizer(characters=characters, add_blank=True)
    config.use_phonemes = False
    model = Vits(config)
    model.load_state_dict(torch.load(weights, map_location="cpu", weights_only=True)["model"])
    model.eval()
    model.length_scale = 0.98
    model.inference_noise_scale_dp = 0.6
    torch.manual_seed(43)
    result = model.inference(torch.tensor([tokenizer.text_to_ids(PHONES)]))
    samples = result["model_outputs"][0, 0].numpy()
    destination.mkdir(parents=True, exist_ok=True)
    # End the reference with a brief pause so the synthesizer doesn't
    # continue the last words of the reference when starting a new line.
    pcm = (samples / max(0.1, np.abs(samples).max()) * 28000).astype(np.int16)
    write(destination / "voice.wav", 22050, np.pad(pcm, (0, round(22050 * 0.28))))
    (destination / "transcript.txt").write_text(TRANSCRIPT, encoding="utf-8")


if __name__ == "__main__":
    create(Path(sys.argv[1]), Path(sys.argv[2]))
