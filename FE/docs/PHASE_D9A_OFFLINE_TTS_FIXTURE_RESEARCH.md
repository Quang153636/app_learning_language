# D9A — Offline pronunciation fixture source research

**Checked:** 2026-12-20. **Status:** proposal for Owner decision; no voice, WAV, model, or executable was downloaded, generated, registered, or used. This note does not establish pronunciation quality or production rights.

## Candidate for a local internal fixture

**eSpeak NG CLI** is the simplest candidate for four-language WAV fixtures. Its official [language list](https://github.com/espeak-ng/espeak-ng/blob/master/docs/languages.md) lists English (`en`/`en-us`), Mandarin (`cmn`), Japanese (`ja`), and Korean (`ko`). The list says the installed version must be checked with `espeak-ng --voices`; Japanese is specifically marked for **Hiragana/Katakana input**, so a Japanese term containing Kanji would need separately reviewed reading text. The [official manual](https://github.com/espeak-ng/espeak-ng/blob/master/src/espeak-ng.1.ronn) documents `-v` to select a voice and `-w` to write a WAV file. Run it as a local executable only, without integrating the executable into Flutter or the Backend runtime.

The [project README](https://github.com/espeak-ng/espeak-ng) states that eSpeak NG is GPL-3.0-or-later and describes its formant synthesis as less natural than larger systems. [GPLv3 section 2](https://gcc.gnu.org/onlinedocs/libstdc%2B%2B/manual/appendix_gpl.html) says program output is covered by the GPL only if the output itself is a covered work. That is a general license rule, **not** an eSpeak-specific grant of rights in every audio file. The Owner should approve the exact installed distribution, source texts/readings, voice data, attribution/redistribution plan and intended *internal test only* use before a fixture is created or supplied. No production or commercial permission is inferred here.

Suggested later workflow, **only after Owner approval**:

1. Install a pinned official [eSpeak NG release](https://github.com/espeak-ng/espeak-ng/releases) locally. Record binary version and source URL/checksum. Do not ship its executable or voice data in the app.
2. Confirm `espeak-ng --voices=en`, `--voices=cmn`, `--voices=ja`, and `--voices=ko` show actual installed voices. Use Owner-approved synthetic vocabulary text; for Japanese, provide a reviewed Kana reading.
3. Generate one isolated WAV per approved `(language, term, contentVersion)` with the documented `-v` and `-w` options. A generation example is `espeak-ng -v en -w out.wav "apple"`; it has **not** been run. No online endpoint, API key, or billing is involved in this CLI command.
4. Have a competent speaker review each pronunciation. Reject silent, clipped, wrong-language and wrong-reading output. Record term, language, reading, eSpeak version/voice, file SHA-256, rights decision and reviewer. Keep WAVs in the ignored local fixture area; register only exact approved content versions in the Backend fixture map. Quality of a generated clip is a separate review from the tool license.

## Alternative and reason it is not the default

[Piper](https://github.com/OHF-Voice/piper1-gpl) is a local neural TTS engine, but its [voice licensing guide](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/LICENSING.md) says the engine is GPL-3.0-or-later and the project grants **no license over voice models**: each model's `MODEL_CARD`, dataset and fine-tuning chain need separate review. Its current [commercial-use inventory](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/COMMERCIAL_USE.md) lists some English, Japanese and Chinese models but no Korean model. Names and model lineage can change. Piper is therefore not a four-language rights-cleared choice on this evidence. The old [rhasspy/piper voice list](https://github.com/rhasspy/piper/blob/master/VOICES.md) also lacks Japanese and Korean and the repository points to the new project. Do not infer a right to use a model from engine license, model availability, or a download link.

## Decision gate

Owner to approve the proposed eSpeak NG source and **internal-use rights decision**, plus the exact words/readings and reviewer, before any generated WAV enters the Backend fixture map. Until then, D9A may use mocked WAV bytes in automated tests, while Android playback and pronunciation quality remain **Pending Verification**. No Cloud TTS or synthetic tone is a substitute for a reviewed pronunciation fixture.
