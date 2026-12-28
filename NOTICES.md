# Credits

Muse is built on the work of many people. Thank you. Each part below keeps its own licence.

## The demo song

Music - "Let It In" by Josh Woodward. Free download: [https://www.joshwoodward.com/](https://www.joshwoodward.com/)

Licence: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). From the album [Ashes](https://archive.org/details/JoshWoodward-Ashes). Muse gives you the file unchanged.

## Instrument samples

The Chords page plays these.

- Piano: [Salamander Grand Piano](https://archive.org/details/SalamanderGrandPianoV3) by Alexander Holm, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Muse uses some of the notes, as the MP3 files that Tone.js hosts.
- Guitar: acoustic guitar from [tonejs-instruments](https://github.com/nbrosowsky/tonejs-instruments) by nbrosowsky, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Its source list names the [University of Iowa Electronic Music Studios](https://theremin.music.uiowa.edu/MIS.html). Muse cut each note to 3.5 seconds and saved it as AAC.

## Models

The models that listen to your songs. A licence here is the one the publisher of the weights states.

- Beats: [Beat This!](https://github.com/CPJKU/beat_this) by the Institute of Computational Perception, JKU Linz. Code and weights: MIT. When the authors' own page does not answer, Muse takes the same file from a copy by [Audante](https://huggingface.co/Audante/beat-this-final0) or [teamup-tech](https://huggingface.co/teamup-tech/Beat-This-weights), both MIT.
- Stems: Demucs (htdemucs) by Meta, [converted for Apple chips](https://huggingface.co/ssmall256/demucs-mlx) by ssmall256. The page of the converted weights states MIT. The [author of Demucs](https://github.com/adefossez/demucs) writes that the licence of the weights is not clear.
- Chords: the [lv-chordia](https://pypi.org/project/lv-chordia/) models by Junyan Jiang, Ke Chen, Wei Li and Gus Xia. The page states no licence for the weights on their own. The package that holds them is MIT.
- Key: [S-KEY](https://github.com/deezer/skey) by Deezer. Code: MIT. The page states that you may use the weights only for non-commercial research purposes.
- Sections: [All-In-One](https://huggingface.co/taejunkim/allinone) by Taejun Kim and Juhan Nam. The page of the weights states MIT.
- Words: [wav2vec 2.0](https://huggingface.co/facebook/wav2vec2-base-960h) (wav2vec2-base-960h) by Meta. The page of the weights states Apache-2.0.

## Programs

Muse downloads these from their makers.

- [Bun](https://github.com/oven-sh/bun) by Oven: MIT. It holds JavaScriptCore and WebKit (LGPL-2), TinyCC (LGPL-2.1) and other libraries. [Its licence page](https://github.com/oven-sh/bun/blob/main/LICENSE.md) lists them all.
- [uv](https://github.com/astral-sh/uv) by Astral: Apache-2.0 or MIT.
- [Python](https://www.python.org/), as built by [python-build-standalone](https://github.com/astral-sh/python-build-standalone): the PSF licence. The parts inside it have [their own licences](https://gregoryszorc.com/docs/python-build-standalone/main/running.html).
- [FFmpeg](https://ffmpeg.org/) and FFprobe, as built by [Martin Riedl](https://ffmpeg.martin-riedl.de): GPL-3.0-or-later. FFmpeg itself is [LGPL-2.1-or-later](https://ffmpeg.org/legal.html). This build holds GPL parts, such as x264 and x265, so the whole program is under the GPL. Its page lists every library in it and links to the build script.

## Apple frameworks

Muse's own small program for bar lines uses only frameworks that are part of macOS. It has no other dependency.

## JavaScript packages

These are part of the app. Their licence text is at the end of this page.

- react: MIT. Copyright (c) Meta Platforms, Inc. and affiliates.
- react-dom: MIT. Copyright (c) Meta Platforms, Inc. and affiliates.
- scheduler: MIT. Copyright (c) Meta Platforms, Inc. and affiliates.
- zod: MIT. Copyright (c) 2025 Colin McDonnell.

## Python packages

Your Mac downloads these when Muse sets up. Each one holds its own licence text.

- all-in-one-mps: MIT.
- antlr4-python3-runtime: BSD.
- anyio: MIT.
- beat-this: MIT.
- certifi: MPL-2.0.
- cffi: MIT-0.
- charset-normalizer: MIT.
- click: BSD-3-Clause.
- cloudpickle: BSD-3-Clause.
- contourpy: BSD-3-Clause.
- cycler: BSD-3-Clause.
- decorator: BSD-2-Clause.
- demucs: MIT.
- demucs-mlx: MIT.
- einops: MIT.
- filelock: MIT.
- fonttools: MIT.
- fsspec: BSD-3-Clause.
- h11: MIT.
- h5py: BSD-3-Clause. It holds HDF5 and zlib, each under its own licence.
- hf-xet: Apache-2.0.
- httpcore2: BSD-3-Clause.
- httpx2: BSD-3-Clause.
- huggingface-hub: Apache-2.0.
- hydra-core: MIT.
- idna: BSD-3-Clause.
- importlib-resources: Apache-2.0.
- jinja2: BSD-3-Clause.
- joblib: BSD-3-Clause.
- julius: MIT.
- kiwisolver: BSD-3-Clause.
- lameenc: LGPL-3.0-or-later. It holds LAME, under the LGPL.
- lazy-loader: BSD-3-Clause.
- librosa: ISC.
- llvmlite: BSD-2-Clause, and Apache-2.0 with LLVM exception.
- lv-chordia: MIT.
- markupsafe: BSD-3-Clause.
- matplotlib: Matplotlib licence, based on the PSF licence. It holds fonts (DejaVu, STIX and others), each under its own licence.
- mido: MIT.
- mlx: MIT.
- mlx-audio-io: MIT. It holds libsoxr and LAME, both under the LGPL, and minimp3 and dlpack.
- mlx-metal: MIT.
- mlx-spectro: MIT.
- mpmath: BSD-3-Clause.
- msgpack: Apache-2.0.
- narwhals: MIT.
- natten-mps: MIT.
- networkx: BSD-3-Clause.
- nnaudio: MIT.
- numba: BSD-2-Clause.
- numpy: BSD-3-Clause, with parts under 0BSD, MIT, Zlib and CC0-1.0.
- omegaconf: BSD-3-Clause.
- packaging: Apache-2.0 or BSD-2-Clause.
- pillow: MIT-CMU. It holds image libraries, each under its own licence.
- platformdirs: MIT.
- pooch: BSD-3-Clause.
- pretty-midi: MIT. It holds the TimGM6mb soundfont, under [GPL-2](https://metadata.ftp-master.debian.org/changelogs/main/t/timgm6mb-soundfont/stable_copyright). Muse does not use the soundfont.
- pycparser: BSD-3-Clause.
- pydub: MIT.
- pyparsing: MIT.
- python-dateutil: BSD-3-Clause.
- pyyaml: MIT.
- requests: Apache-2.0.
- rotary-embedding-torch: MIT.
- safetensors: Apache-2.0.
- scikit-learn: BSD-3-Clause. It holds the LLVM OpenMP library, under Apache-2.0 with LLVM exception.
- scipy: BSD-3-Clause. It holds OpenBLAS (BSD), the GCC runtime libraries (GPL-3.0 with the GCC runtime exception) and libquadmath (LGPL-2.1-or-later).
- setuptools: MIT.
- six: MIT.
- skey: MIT for the code. The model in it has other terms: see Models.
- soundfile: BSD-3-Clause. It holds libsndfile (LGPL-2.1), with FLAC, Ogg, Vorbis, Opus, mpg123 and LAME.
- soxr: LGPL-2.1-or-later.
- sphn: Apache-2.0.
- sympy: BSD-3-Clause.
- threadpoolctl: BSD-3-Clause.
- torch: BSD-3-Clause, with parts under Apache-2.0, BSD-2-Clause, BSL-1.0, ISC, MIT and Zlib.
- torchaudio: BSD-2-Clause.
- tqdm: MPL-2.0 and MIT.
- truststore: MIT.
- typing-extensions: PSF-2.0.
- tzdata: Apache-2.0.
- urllib3: MIT.

## The MIT licence

For the JavaScript packages above.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
