# Descript patches on top of FFmpeg 9.1

Patches carried on `descript-9.1`, on top of upstream `release/9.1`.

## How the branch is laid out

From bottom to top:

1. **The latest commit of the base branch**, `upstream/release/9.1`. Each restack rebases
   onto its tip.
2. **Cherry-picks of upstream commits**, with `-x`, in the order they have on master.
   - A series that merged through a PR is carried as the whole merged PR, not as our
     earlier version of it.
   - A commit that builds on other master commits gets those picked too, whole, rather
     than a hand-written adaptation: we stay as close as possible to upstream code.
   - An open PR on code.ffmpeg.org that overlaps one of our patches counts as upstream:
     its commits replace ours, after the merged ones. Their hashes change when the PR is
     updated or merged, so they are picked again at the next restack.
   - Upstream tests its own changes. We do not re-run or regenerate FATE for them: their
     test references are kept as upstream has them, even where they do not match on 9.1.
3. **Our own commits**: what upstream does not have, in any form. They follow the
   interfaces upstream has chosen for the same problem (the mov `best_fit_ts` option
   mirrors the Matroska one), not interfaces upstream has turned down.
4. **This file**, as a single commit at the very top. Edits are folded into it.

A conflict in a pick is resolved by keeping what the commit itself changes and nothing of
the master-only code around it. Tests of features 9.1 does not have are left out.

## What is carried

### From upstream master

| Commits | Upstream | Why it is not in 9.1 |
|---|---|---|
| `tests/fate/mov: seek in a fragmented file with a chapter track`, `avformat/mov: ignore discarded streams when placing the fragment position on seek`, `avformat/mov: keep the current sample when a fragment is inserted at it` | [#25695](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25695) (fMP4 seek with a chapter track) | merged after the 9.1 cut |
| `avcodec/decode: use frame sample rate for calculations related to discarded samples`, `libavcodec/opus/parser: don't override sample rate if it's set`, `libavcodec/opus/dec: ...`, `libavcodec/libopusdec: ...`, `avformat/matroskadec: always use the coded sample rate for intial padding` | master `0cdc6d4223`, `302ede9a29`, `5cb7e42bf7`, `41b9f6ca41`, `c7ecd599b3` (Opus keeps the container's sample rate) | prerequisites of #26238, one series: carried whole, as a part of it decodes Matroska Opus 98 samples long |
| `tests/fate/aac: add a test for spliced ADTS streams`, `avcodec/aac_ac3_parser: derive the duration of spliced ADTS frames` | [#25764](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25764) | merged after the 9.1 cut |
| `tests/fate: check colour tags with unknown or reserved values`, `avcodec/proresdec, avformat/mov: ...`, `avcodec/mpeg12dec: ...`, `avcodec/mpeg4videodec: ...`, `avformat/mov: report reserved vpcC colour tags as unspecified` | [#25140](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25140) (colour tags) | merged after the 9.1 cut |
| `avformat/demux: ignore corrupt packets when estimating the frame rate` | [#25127](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25127) | merged after the 9.1 cut |
| `avformat/seek: leave the pre-roll before the target of avformat_seek_file()`, `avformat: discard the priming or the seek pre-roll after a seek` | [#25102](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25102) (seek vs initial trimming) | 9.1 contains the PR but reverts these two commits, because an always-on pre-roll breaks stream copy from a concat inpoint (#25672). Master keeps them, so they are picked again (`843e83ed2d`, `d19f86ff4c`) as the base of the opt-in below, without their `doc/APIchanges` and version hunks. |
| `tests/fate/preroll: check a concat inpoint on a video keyframe`, `avformat: add a seek_flags option`, `avformat: add AVSEEK_FLAG_PREROLL`, `avformat/seek: with AVSEEK_FLAG_PREROLL set, seek back by the pre-roll`, `fftools/ffplay: seek with the audio pre-roll` | [#25842](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25842) (opt-in pre-roll) | merged after the 9.1 cut; `doc/APIchanges` and version bumps renumbered onto 9.1's micro |
| `tests/fate/mp3: add a test for MPEG audio sample rate changes`, `avcodec/mpegaudiodec: set the sample rate before allocating the frame` | [#25981](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25981) | merged after the 9.1 cut |
| `avcodec/encode: derive the last packet's padding from the padded frame` | master `727c312a71` | prerequisite of the ADPCM muxing commits below |
| `tests/fate: add tests for best-fit Matroska timestamps`, `avcodec/opus/tab: add ff_opus_packet_samples()`, `avcodec/opus/tab: add OPUS_TIMESTAMP_RATE`, `avformat/matroskadec: add the best_fit_ts option`, `avformat/matroskadec: factor out trusting the default duration`, `avformat/matroskadec: fit audio timestamps to samples with best_fit_ts`, `avformat/matroskaenc: pick a clock finer than a sample` | [#25983](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25983) (Matroska best-fit timestamps) | merged after the 9.1 cut. Replaces our two Matroska `AVFMT_FLAG_EXACT_TS` commits. |
| `avcodec/opus/tab: move function definitions to another file` | master `b8c699bfbe` | prerequisite of #26238 |
| `tests/fate/matroska: add a test for Opus streams at 44100 Hz sample rate`, `avcodec/opus/parser: report the duration in units of the sample rate` | [#26238](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26238) | merged after the 9.1 cut |
| `tests/fate/mov: add tests for HE-AAC priming on a core-rate clock`, `avformat/mov: count the samples an edit list skips at the sample rate` | [#26201](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26201) | merged after the 9.1 cut |
| `avformat/apetag: split out the footer parsing and add ff_ape_tag_size()`, `avformat/mp3dec: exclude trailing ID3v1/APE tags from the Xing size check`, `fate/gapless: add a test for an MP3 with a trailing APE tag` | [#25554](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/25554) | merged after the 9.1 cut |
| `tests/fate/gapless: add iTunes mp3 remux test`, `tests/fate/gapless: add libshine mp3 trim test`, `avformat/mp3dec: add the decoder delay to the iTunSMPB priming`, `avcodec/mpegaudio: name the layer III decoder delay`, `avcodec/libshine: declare the encoder delay` | [#26209](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26209) (mp3 gapless trims) | merged after the 9.1 cut; the mp3 pre-roll tests and #26204 below build on it |
| `tests/fate/preroll: compare mp3 decoding after a seek with a full decode`, `fftools/ffplay: leave room for the seek pre-roll in forward seeks`, `avcodec/mpegaudiodec: declare the seek pre-roll` | [#26229](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26229) (mp3 seek pre-roll) | merged after the 9.1 cut. Replaces our `avcodec/mpegaudiodec: export the seek pre-roll`. |
| `avformat/movenc: derive MS ADPCM and IMA WAV sample counts from blocks`, `avformat/movenc: keep packet duration when only the start is trimmed` | master `5abfe3a228`, `c47fe21272` | prerequisites of #26202's IMA ADPCM commit |
| `avformat/ogg/demuxer/vorbis: factor out the page start timestamp`, `... do not truncate the granule of an unparsable page`, `fate/ogg-vorbis: test seeking to the start of a trimmed link`, `... trim the samples before time zero`, `... do not count the priming packet in the end trim` | [#26401](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26401) (Ogg Vorbis start and end trims) | merged after the 9.1 cut. Applied to `libavformat/oggparsevorbis.c`, which master has moved to `ogg/demuxer/vorbis.c`. |
| `tests/fate: add tests for the end trim of audio`, `avformat/demux: move the end trim to a function`, `avformat/demux: keep full packets that round down in the end trim`, `avformat/mov: set the frame size of IMA ADPCM`, `avformat/demux: let demuxers apply the end trim with the packet length`, `avformat/mov: trim the end of Opus from the packet length`, `avformat/mov: trim the end of Vorbis from the packet length`, `avcodec/dca: move the PCM block length to dca.h`, `avformat/mov: trim the end of DTS from the packet length` | [#26202](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26202) (MP4 end trim) | merged after the 9.1 cut. Replaces our `avformat/mov: discard the trimmed samples of an Opus packet`. |
| `avcodec/vorbis_parser: accept setups with 64 modes`, `avcodec/vorbis_parser: use zero mode bits when there is one mode` | [#26570](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26570) | merged after the 9.1 cut |
| `tests/fate/gapless: add mp3 remux test with split encoder delay`, `avformat/mp3enc: sum encoder delay spread over several packets` | [#26204](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26204) (mp3 encoder delay) | merged after the 9.1 cut. Replaces our `avformat/mp3enc: accumulate the encoder delay spread over several packets`. |
| `tests/fate/matroska: seek to the cues of a track with a codec delay`, `avformat/matroskadec: take the codec delay off cue timestamps` | [#26560](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26560) (Matroska cue seeks with a codec delay) | merged after the 9.1 cut |

### From open upstream PRs

| Commits | Upstream | Replaces |
|---|---|---|
| `libavformat/tests/seek: parse the seek timestamps as 64-bit`, `tests/fate/preroll: compare Opus decoding after a seek with a full decode`, `avformat/seek: keep a pre-roll seek before its target`, `avformat/ogg/demuxer/opus: keep a longer pre-roll across chained links`, `avcodec/opus: declare a seek pre-roll of 400 ms`, `avcodec/opus: add a seek_preroll option` | [#26417](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26417), head `90636a4cbc` | our `avcodec: add seek_preroll_mode, ...`. `AVCodecContext.seek_preroll_mode` and `AVSeekPrerollMode` are gone: the Opus decoders declare 400 ms by default, and the `seek_preroll` decoder option changes it. The hunks of the native decoder are ported onto 9.1's decoder init, which master has restructured; libopusdec applies as it is. In `matroska_read_seek()` it overlaps #26560, merged after this PR was last rebased: both changes are kept, the codec delay check first. |
| `tests/fate/mov: test seeks with the pre-roll on recovery points`, `avformat/seek: tell the demuxer that a seek has AVSEEK_FLAG_PREROLL`, `avcodec/parser: add avpriv_parser_full_picture()`, `avformat/mov: seek to a key sample that recovers by the target`, `avcodec/h264_parser: report full pictures after recovery points`, `avcodec/vvc_parser: initialize the first picture's POC MSB`, `avcodec/vvc_parser: report full pictures after GDR pictures` | [#26541](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26541), head `4459f10379` | our two H.264 intra refresh seek commits. The demuxer now asks the codec parser when a picture is whole, so it covers VVC GDR as well as H.264 recovery points. Its `doc/APIchanges` entry and version bumps are renumbered to lavf 63.16.104 and lavc 63.24.101. The SDK planner seeks video to the range start and relies on it (`pkg-rust/media-sdk/src/plan.rs` in the monorepo). In `libavformat/seek.c` it overlaps #26417 in `av_seek_frame()` and `avformat_seek_file()`: both changes are kept. |

### Our own

| Commits | Status | Notes |
|---|---|---|
| `avformat/mov: add the best_fit_ts option` | no upstream PR yet | The MOV counterpart of the Matroska demuxer's `best_fit_ts` from #25983: audio timestamps rebuilt from the packet lengths, in a sample time base. It replaces `AVFMT_FLAG_EXACT_TS`, which upstream will not take. A private option, so no version bump. |

Versions: lavf 63.16.104, lavc 63.24.101 (9.1's minor, our micro).

## What callers have to do

- **Pre-roll.** Callers that decode after a seek must set `seek_flags=preroll` or pass
  `AVSEEK_FLAG_PREROLL` (`pkg-rust/libav/core/src/demux.rs` in the monorepo), otherwise
  the declared pre-roll has no effect.
- **Opus pre-roll.** `seek_preroll_mode` no longer exists, so callers must stop passing
  `seek_preroll_mode=exact`. What it asked for is now the default: the Opus decoders
  declare 400 ms, the shortest pre-roll upstream measured within 1 LSB of a continuous
  decode. The `seek_preroll` decoder option (a duration) changes it.
- **Opus sample rate.** An Opus stream now reports the sample rate its container gives
  (44100 Hz for a file made from 44.1 kHz audio) where 9.1 always said 48000. The decoders
  still output 48 kHz frames. Probe output changes for such files.
- **Exact timestamps.** `best_fit_ts=1`, a private option of both the MOV and the
  Matroska demuxers. `fflags=+exact_ts` no longer exists.
- **Matroska output.** The muxer now always picks a clock finer than a sample (for
  instance 1/100000 instead of 1/1000), where ours only did with the flag.
- **Bindings.** `AVCodecContext` loses its trailing `seek_preroll_mode` field and
  `AVFMT_FLAG_EXACT_TS` is gone, while the libavcodec version stays 63.24.101: regenerate
  the Rust bindings in `pkg-rust/libav/sys`.

## Test state

The two FATE tests of our own commit pass (`mov-mp4-aac-best-fit-ts`,
`mov-mp4-aac-sbr-best-fit-ts`).

Upstream references are kept as on master. A full run on 2026-12-04 (6111 tests) leaves
26 upstream tests that do not match on 9.1:

- File checksum only, the packets match (9.1's muxers write a few bytes differently):
  `matroska-encoding-delay`, `mov-aac-head-skip-duration`, the nine `mov-adpcm-*`,
  `mov-mp4-{opus,opus-cenc,vorbis,dts}-trim`, and `mov-mp4-h264-intra-refresh-seek` with
  its `-large-sei` and `-two-tracks` variants.
- `preroll-mp3-declared`, `preroll-mp3-itunes-declared`, `gapless-mp3-side-data`: master
  exports the mp3 `initial_padding` in the stream parameters, 9.1 does not.
- `hls-shared-renditions-demux`: the WebVTT time base is 1/1000 on 9.1, 1/90000 on master.
- `preroll-opus-mkv-landing-bounded`, `-bounded-short`, `-cue-bounded` (#26417): they
  land one cue earlier than the references, which were written before #26560 moved the
  cue timestamps back by the codec delay: without #26560 they land where the references
  say. To settle upstream when #26417 is rebased.
- `mov-mp4-vvc-gdr-seek` (#26541): its sample is not in the FATE suite yet.

## Merged upstream but not carried

- [#26358](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26358) (Ogg muxer trims, 19 commits): the monorepo does not mux Ogg outside a test fixture generator.
- [#26466](https://code.ffmpeg.org/FFmpeg/FFmpeg/pulls/26466) (shine 4.0 API): the build does not link libshine.

## Dropped on 2026-12-01

- `avcodec/bsf/side_data: set the fields of skip samples`: no caller left in the monorepo.
- `AVFMT_FLAG_EXACT_TS` and `seek_preroll_mode`: replaced by what upstream chose, see above.

## Not carried from 9.0, because 9.1 contains them

The ID3v2 COMM/USLT series, the Ogg Vorbis trimming rework, the `trim` BSF, the AAC missing
channel element fix (#24641), the `side_data` BSF (#25101, in its merged form), and the rest
of #25102. Our removal of the legacy ID3v2 COMM keys is not carried: 9.1 keeps them behind
the deprecated `legacy_id3v2_comm_keys` flag, off by default, until the next major version.

## Why each one exists

- **fMP4 seek with a chapter track (#25695).** With `use_mfra_for`, a seek in a fragmented
  MP4 that carries a chapter track resumed reading from the first fragment. MTS seeks into
  such files decoded from the file start and timed out or returned the wrong segment.
- **Colour tags (#25140).** swscale rejects frames with reserved or invalid colour tags
  (`ENOTSUP`); FFmpeg 7.1 ignored them. ProRes, H.264 in mov and VP9 in mov files carry such
  values in production.
- **Pre-roll (#25102, #25842, #26229, #26417).** A decode after a seek needs the audio
  pre-roll before the target. Upstream made it opt-in so that stream copy lands where it
  asked, and the mp3 and Opus decoders declare how much they need.
- **Spliced ADTS (#25764).** The AAC parser gave the frames of an ADTS stream that changes
  between LC and HE mid-stream the frame duration of the probed stream.
- **Probe frame rate (#25127).** A corrupt packet holding part of a frame skewed the frame
  rate estimated from the few probed packets.
- **Opus sample rate (#26238 and its prerequisites).** The parser reported durations at
  48 kHz whatever the stream's rate, so a demuxer declaring another rate gave packets a
  wrong duration. It is also what #26417's tests and decoder changes are written against.
- **HE-AAC edit lists (#26201).** The mov demuxer counted the samples an edit list skips
  in the track's clock, often the core rate for HE-AAC with explicit SBR, so an edit
  starting mid-packet kept the samples before it.
- **mp3 trailing tags (#25554).** A large ID3v1 or APE tag at the end of an mp3 made the
  demuxer drop the Xing frame count: a duration too long by the tag size, and no gapless
  trim.
- **MPEG audio sample rate (#25981).** The decoder allocated the frame with the previous
  sample rate when the rate changes mid-stream.
- **MP4 end trim (#26202).** Opus in MP4 trims the end of the stream by shortening the
  last sample, which the demuxer did not turn into discard padding: a 2 s stream decoded
  to 2.0135 s.
- **Ogg Vorbis trims (#26401) and Vorbis setups (#26570).** The Ogg demuxer counted the
  priming packet in the end trim when the last page also holds the first packet, and played
  the samples a negative start time places before time zero. The Vorbis parser read one
  mode bit for a setup with a single mode, which gave wrong packet durations, and rejected
  setups with 64 modes.
- **Matroska cue seeks (#26560).** A cue holds the timestamp of its block before the codec
  delay, while the index and the skip after a seek use it after the delay, so a seek (Opus
  in WebM) could skip the block a cue names and resume at a later one.
- **mp3 encoder delay (#26204).** libmp3lame at low sample rates spreads its delay over
  several packets, and the muxer only counted the first.
- **Exact timestamps (#25983, mov `best_fit_ts`).** Container clocks coarser than a
  sample round packet timestamps, so a seek lands up to half a tick away from the sample
  it names. With `best_fit_ts` the demuxers rebuild audio timestamps from the packet
  lengths.
- **Recovery point seek (#26541).** H.264 from low latency encoders (x264
  `intra-refresh=1`) has no IDR picture after the first one: its key samples are recovery
  points, and the pictures decoded from one are whole `recovery_frame_cnt` reference
  pictures later. VVC with gradual decoding refresh is the same. A seek landed on the key
  sample before the target, and the decoder dropped the frames up to the end of the
  recovery. With `seek_flags=preroll` the mov demuxer asks the codec parser when the
  picture of a key sample is whole, and lands on a key sample that recovers by the target.
  Files whose key samples are all IDR pictures seek as before.

## After an upstream merge

1. Restack as laid out above: rebase onto the tip of the base branch, replace our commits
   and the open-PR picks with the merged ones, and drop what the base now contains.
2. Update this file.
3. Rebuild through `descriptinc/ffmpeg-mts-build`. A `+bN` is a working build until the
   monorepo change that pins it is merged to `main`: until then rebuild the same `N` in
   place (`bump=false`), and take a new `N` only for the first build after that merge.
4. Update the pinned build and `commit=` in `pkg-rust/libav/sys` (monorepo), regenerate
   the bindings, and re-run the 7 vs 9 comparison before deploying.
