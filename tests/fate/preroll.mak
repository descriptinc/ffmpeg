# Codecs that need samples discarded: the priming at the start of a stream,
# and the pre-roll before the target of a seek.
#
# For each sample: the priming and pre-roll declared for the audio stream,
# the first packets read after a seek, and the timing of the decoded output
# after a seek, with and without the samples before the target. The output
# is silenced, as only its timing is compared and the decoders are not
# bit-exact across platforms. The match tests below compare two decodes made
# in the same run instead, which are equal on any platform once converged.

PREROLL_SEEK_TS = 0.53
PREROLL_OPT = -seek_flags preroll

# 1: test name, 2: demuxer, 3: decoder, 4: sample
define FATE_PREROLL_TEST
FATE_PREROLL_FFPROBE-$(call DEMDEC, $(2), $(3)) += fate-preroll-$(1)-declared fate-preroll-$(1)-landing
fate-preroll-$(1)-declared: CMD = run ffprobe$(PROGSSUF)$(EXESUF) -select_streams a:0 -show_entries stream=codec_name,sample_rate,initial_padding,seek_preroll -print_format compact $(TARGET_SAMPLES)/$(4)
fate-preroll-$(1)-landing: CMD = run ffprobe$(PROGSSUF)$(EXESUF) $(PREROLL_OPT) -select_streams a:0 -read_intervals $(PREROLL_SEEK_TS)%+\#3 -show_entries packet=pts,dts,duration -print_format compact $(TARGET_SAMPLES)/$(4)
FATE_PREROLL_FFMPEG-$(call FRAMECRC, $(2), $(3), PCM_S16LE_ENCODER ARESAMPLE_FILTER VOLUME_FILTER) += fate-preroll-$(1)-decode
fate-preroll-$(1)-decode: CMD = framecrc $(PREROLL_OPT) -ss $(PREROLL_SEEK_TS) -t 0.15 -i $(TARGET_SAMPLES)/$(4) -map 0:a:0 -af volume=0,aresample -c:a pcm_s16le
FATE_PREROLL_FFMPEG-$(call FRAMECRC, $(2), $(3), PCM_S16LE_ENCODER ARESAMPLE_FILTER VOLUME_FILTER) += fate-preroll-$(1)-decode-noaccurate
fate-preroll-$(1)-decode-noaccurate: CMD = framecrc $(PREROLL_OPT) -noaccurate_seek -ss $(PREROLL_SEEK_TS) -t 0.15 -i $(TARGET_SAMPLES)/$(4) -map 0:a:0 -af volume=0,aresample -c:a pcm_s16le
endef

$(eval $(call FATE_PREROLL_TEST,aac-mov,MOV,AAC,gapless/102400samples_qt-lc-aac.m4a))
$(eval $(call FATE_PREROLL_TEST,aac-caf,CAF,AAC,caf/aac.caf))
$(eval $(call FATE_PREROLL_TEST,aac-adts,AAC,AAC,aac/id3v2.aac))
$(eval $(call FATE_PREROLL_TEST,aac-flv,FLV,AAC,h264/test-4867.flv))
$(eval $(call FATE_PREROLL_TEST,aac-mkv,MATROSKA,AAC,mkv/test7_cut.mkv))
$(eval $(call FATE_PREROLL_TEST,aac-he-adts,AAC,AAC,audiomatch/tones_afconvert_44100_stereo_aac_he.adts))
$(eval $(call FATE_PREROLL_TEST,aac-he-implicit-mov,MOV,AAC,aac/CT_DecoderCheck/sbr_i-ps_i.mp4))
$(eval $(call FATE_PREROLL_TEST,opus-ogg,OGG,OPUS,audiomatch/tones_opus_48000_stereo.opus))
$(eval $(call FATE_PREROLL_TEST,opus-mkv,MATROSKA,OPUS,mkv/codec_delay_opus.mkv))
$(eval $(call FATE_PREROLL_TEST,opus-caf,CAF,OPUS,caf/opus.caf))
$(eval $(call FATE_PREROLL_TEST,opus-mpegts,MPEGTS,OPUS,opus/test-8-7.1.opus-small.ts))
$(eval $(call FATE_PREROLL_TEST,mp3,MP3,MP3FLOAT,gapless/gapless.mp3))
$(eval $(call FATE_PREROLL_TEST,mp3-itunes,MP3,MP3FLOAT,gapless/gapless-itunes.mp3))

# Decoded output after a seek, compared with the same span decoded from the
# start of the stream: only the frames that match it exactly are printed. A
# decoder that converges to the exact output once its pre-roll is discarded
# prints every frame from the target on.
# 1: test name, 2: demuxer, 3: decoder, 4: decoder name, 5: sample
define FATE_PREROLL_MATCH_TEST
FATE_PREROLL_FFMPEG-$(call FRAMECRC, $(2), $(3), PCM_S16LE_ENCODER ARESAMPLE_FILTER AMIX_FILTER ASTATS_FILTER AMETADATA_FILTER ATRIM_FILTER ASETPTS_FILTER) += fate-preroll-$(1)-match
fate-preroll-$(1)-match: CMD = framecrc $(PREROLL_OPT) -ss $(PREROLL_SEEK_TS) -t 0.3 -c:a $(4) -i $(TARGET_SAMPLES)/$(5) -c:a $(4) -i $(TARGET_SAMPLES)/$(5) -filter_complex "[0:a:0]asetpts=PTS-STARTPTS[seek];[1:a:0]atrim=start=$(PREROLL_SEEK_TS):duration=0.3,asetpts=PTS-STARTPTS[full];[seek][full]amix=inputs=2:weights=1|-1:duration=shortest,astats=metadata=1:reset=1:measure_overall=Peak_level:measure_perchannel=none,ametadata=mode=select:key=lavfi.astats.Overall.Peak_level:value=-inf:function=expr:expr=eq(FRAMEVAL\,USERVAL),aresample" -c:a pcm_s16le
endef

$(eval $(call FATE_PREROLL_MATCH_TEST,mp3,MP3,MP3FLOAT,mp3float,gapless/gapless.mp3))
$(eval $(call FATE_PREROLL_MATCH_TEST,mp3-itunes,MP3,MP3FLOAT,mp3float,gapless/gapless-itunes.mp3))

# After a seek, Opus converges to a continuous decode, and a finite pre-roll
# does not guarantee an exact match: the frames printed are those within
# 1 LSB of it, silenced so that the output does not depend on the platform.
# amix halves the difference, so 1 LSB is -96.33 dB. The seek points are
# ones where the decoder converges slowly.
# 1: test name, 2: sample, 3: seek target
define FATE_PREROLL_OPUS_MATCH_TEST
FATE_PREROLL_FFMPEG-$(call FRAMECRC, MATROSKA, OPUS, PCM_S16LE_ENCODER ARESAMPLE_FILTER AMIX_FILTER ASTATS_FILTER AMETADATA_FILTER ATRIM_FILTER ASETPTS_FILTER VOLUME_FILTER) += fate-preroll-opus-$(1)-match
fate-preroll-opus-$(1)-match: CMD = framecrc $(PREROLL_OPT) -ss $(3) -t 0.3 -c:a opus -i $(TARGET_SAMPLES)/$(2) -c:a opus -i $(TARGET_SAMPLES)/$(2) -filter_complex "[0:a:0]asetpts=PTS-STARTPTS[seek];[1:a:0]atrim=start=$(3):duration=0.3,asetpts=PTS-STARTPTS[full];[seek][full]amix=inputs=2:weights=1|-1:duration=shortest,astats=metadata=1:reset=1:measure_overall=Peak_level:measure_perchannel=none,ametadata=mode=select:key=lavfi.astats.Overall.Peak_level:value=-96.33:function=less,volume=0,aresample" -c:a pcm_s16le
endef

$(eval $(call FATE_PREROLL_OPUS_MATCH_TEST,celt,opus/testvector11.mka,9.25))
$(eval $(call FATE_PREROLL_OPUS_MATCH_TEST,silk,opus/testvector04.mka,6.66))
$(eval $(call FATE_PREROLL_OPUS_MATCH_TEST,hybrid,opus/testvector06.mka,8.88))

# A shorter pre-roll set with the decoder option.
FATE_PREROLL_FFPROBE-$(call DEMDEC, CAF, OPUS) += fate-preroll-opus-caf-declared-option
fate-preroll-opus-caf-declared-option: CMD = run ffprobe$(PROGSSUF)$(EXESUF) -seek_preroll 0.2 -select_streams a:0 -show_entries stream=codec_name,sample_rate,initial_padding,seek_preroll -print_format compact $(TARGET_SAMPLES)/caf/opus.caf
# Probing reopens the decoder on MPEG-TS without its options, so the
# default applies.
FATE_PREROLL_FFPROBE-$(call DEMDEC, MPEGTS, OPUS) += fate-preroll-opus-mpegts-declared-option
fate-preroll-opus-mpegts-declared-option: CMD = run ffprobe$(PROGSSUF)$(EXESUF) -seek_preroll 0.2 -select_streams a:0 -show_entries stream=codec_name,sample_rate,initial_padding,seek_preroll -print_format compact $(TARGET_SAMPLES)/opus/test-8-7.1.opus-small.ts

# A seek that lands inside the priming, which here spans the first three
# packets: the rest of the priming, or the pre-roll if longer, is skipped.
FATE_PREROLL_FFMPEG-$(call FRAMECRC, CAF, AAC, PCM_S16LE_ENCODER ARESAMPLE_FILTER VOLUME_FILTER) += fate-preroll-aac-caf-decode-in-priming
fate-preroll-aac-caf-decode-in-priming: CMD = framecrc $(PREROLL_OPT) -noaccurate_seek -ss 0.01 -t 0.1 -i $(TARGET_SAMPLES)/caf/aac.caf -af volume=0,aresample -c:a pcm_s16le

# A forward seek, as ffplay does: the range starts before the target and is
# open at the end.
FATE_PREROLL_SEEK-$(call DEMDEC, MOV, AAC) += fate-preroll-aac-mov-seek-forward
fate-preroll-aac-mov-seek-forward: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/gapless/102400samples_qt-lc-aac.m4a -seekforw 530000 -seekmin 400000 -frames 2 -duration 3 $(PREROLL_OPT)

# A seek past the end lands on the last packet, which carries the padding
# to discard at the end of the stream.
# The Opus pre-roll is shortened to the container's, so that it lands there
# too.
FATE_PREROLL_FFPROBE-$(call DEMDEC, CAF, AAC) += fate-preroll-aac-caf-landing-end
fate-preroll-aac-caf-landing-end: CMD = run ffprobe$(PROGSSUF)$(EXESUF) $(PREROLL_OPT) -select_streams a:0 -read_intervals 5.45%+\#2 -show_entries packet=pts,duration:packet_side_data=skip_samples,discard_padding -print_format compact $(TARGET_SAMPLES)/caf/aac.caf
FATE_PREROLL_FFPROBE-$(call DEMDEC, MATROSKA, OPUS) += fate-preroll-opus-mkv-landing-end
fate-preroll-opus-mkv-landing-end: CMD = run ffprobe$(PROGSSUF)$(EXESUF) $(PREROLL_OPT) -seek_preroll 0 -select_streams a:0 -read_intervals 1.1%+\#2 -show_entries packet=pts,duration:packet_side_data=skip_samples,discard_padding -print_format compact $(TARGET_SAMPLES)/mkv/codec_delay_opus.mkv

# A seek close enough to the start that the pre-roll moves the target to it.
FATE_PREROLL_FFPROBE-$(call DEMDEC, OGG, OPUS) += fate-preroll-opus-ogg-landing-start
fate-preroll-opus-ogg-landing-start: CMD = run ffprobe$(PROGSSUF)$(EXESUF) $(PREROLL_OPT) -select_streams a:0 -read_intervals 0.05%+\#2 -show_entries packet=pts -print_format compact $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.opus

# The same seek with a lower bound and an open upper bound.
FATE_PREROLL_SEEK-$(call DEMDEC, OGG, OPUS) += fate-preroll-opus-ogg-landing-start-bounded
fate-preroll-opus-ogg-landing-start-bounded: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.opus -seekforw 50000 -seekmin 0 -frames 2 -duration 0 $(PREROLL_OPT)

# The first page is outside the lower bound, but the second page is inside.
FATE_PREROLL_SEEK-$(call DEMDEC, OGG, OPUS) += fate-preroll-opus-ogg-landing-min
fate-preroll-opus-ogg-landing-min: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.opus -seekforw 1050000 -seekmin 800000 -frames 1 -duration 0 $(PREROLL_OPT)

# A seek between two bounds that exclude the start, the target closer to the
# lower one once moved back: the page before the target is within both.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded
fate-preroll-opus-ogg-landing-bounded: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 1450000 -seekmin 900000 -seekmax 1650000 -frames 1 -duration 0 $(PREROLL_OPT)

# The same with the lower bound within the pre-roll: the page after the
# lower bound is within both.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-min
fate-preroll-opus-ogg-landing-bounded-min: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 2300000 -seekmin 1950000 -seekmax 2400000 -frames 1 -duration 0 $(PREROLL_OPT)

# Both directions are possible, but the page before the moved target is
# outside the requested interval even after discarding the full pre-roll.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-next
fate-preroll-opus-ogg-landing-bounded-next: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 2020000 -seekmin 1500000 -seekmax 2500000 -frames 1 -duration 0 $(PREROLL_OPT)

# AAC's pre-roll moves the target between two video keyframes. The next
# keyframe is inside the interval, and the file start is not.
FATE_PREROLL_SEEK-$(call DEMDEC, MOV, AAC H264) += fate-preroll-aac-mov-seek-bounded-next
fate-preroll-aac-mov-seek-bounded-next: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/h264/twofields_packet.mp4 -seekforw 920000 -seekmin 750000 -seekmax 1080000 -frames 2 -duration 0 $(PREROLL_OPT)

# The distances point forward even with a short pre-roll, to a page past
# the upper bound: the page before the target is within both bounds.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-retry
fate-preroll-opus-ogg-landing-bounded-retry: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 1100000 -seekmin 950000 -seekmax 1300000 -frames 1 -duration 0 $(PREROLL_OPT)

# The upper bound is the target: the page before the lower bound presents
# within the bounds after the pre-roll.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-upper
fate-preroll-opus-ogg-landing-bounded-upper: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 1900000 -seekmin 1100000 -seekmax 1900000 -frames 1 -duration 0 $(PREROLL_OPT)

# The lower bound stops the pre-roll, and the next page is past the moved
# upper bound but within the requested one.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-clamped
fate-preroll-opus-ogg-landing-bounded-clamped: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 1570000 -seekmin 1540000 -seekmax 2020000 -frames 1 -duration 0 $(PREROLL_OPT)

# The page before the lower bound presents within the bounds after the
# pre-roll, and the next page does not.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-late
fate-preroll-opus-ogg-landing-bounded-late: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 1800000 -seekmin 1050000 -seekmax 2000000 -frames 1 -duration 0 $(PREROLL_OPT)

# The cue within the bounds presents past the upper one after the pre-roll,
# and the cue before it within both.
FATE_PREROLL_SEEK-$(call DEMDEC, MATROSKA, OPUS) += fate-preroll-opus-mkv-landing-bounded
fate-preroll-opus-mkv-landing-bounded: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.mka -seekforw 1450000 -seekmin 900000 -seekmax 1650000 -frames 1 -duration 0 $(PREROLL_OPT)

# The first page presents at the start of the file, before the lower bound,
# and the next one past the upper bound.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-first
fate-preroll-opus-ogg-landing-bounded-first: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 700000 -seekmin 200000 -seekmax 1200000 -frames 1 -duration 0 $(PREROLL_OPT)

# A seek on the video stream: the keyframe before the lower bound presents
# there, with no pre-roll of its own.
FATE_PREROLL_SEEK-$(call DEMDEC, MATROSKA, AAC H264) += fate-preroll-aac-mkv-seek-video-bounded
fate-preroll-aac-mkv-seek-video-bounded: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/mkv/test7_cut.mkv -seekforw 2100000 -seekmin 2010000 -seekmax 3010000 -frames 1 -duration 0 $(PREROLL_OPT)

# A forward seek even with a short pre-roll: the cue before the target is
# estimated to present within the bounds after the pre-roll, and the next one
# past the upper bound.
FATE_PREROLL_SEEK-$(call DEMDEC, MATROSKA, OPUS) += fate-preroll-opus-mkv-landing-bounded-short
fate-preroll-opus-mkv-landing-bounded-short: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.mka -seekforw 1030000 -seekmin 930000 -seekmax 1500000 -frames 1 -duration 0 $(PREROLL_OPT)

# The lower bound is the target, and the next page presents past the upper
# bound after the pre-roll.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-bounded-exact
fate-preroll-opus-ogg-landing-bounded-exact: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 2200000 -seekmin 2200000 -seekmax 3200000 -frames 1 -duration 0 $(PREROLL_OPT)

# The cue after the moved target is past its first packet: that packet is
# past the upper bound.
FATE_PREROLL_SEEK-$(call DEMDEC, MATROSKA, OPUS) += fate-preroll-opus-mkv-landing-cue-bounded
fate-preroll-opus-mkv-landing-cue-bounded: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/audiomatch/tones_opus_48000_stereo.mka -seekforw 550000 -seekmin 50000 -seekmax 600000 -frames 1 -duration 0 $(PREROLL_OPT)

# A seek on the default video stream: the audio packet before the keyframe
# presents within the bounds after its pre-roll.
FATE_PREROLL_SEEK-$(call DEMDEC, MATROSKA, AAC H264) += fate-preroll-aac-mkv-seek-active-audio
fate-preroll-aac-mkv-seek-active-audio: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/mkv/test7_cut.mkv -seekforw 1900000 -seekmin 1600000 -seekmax 2025000 -frames 3 -duration 0 $(PREROLL_OPT)

# A forward seek whose lower bound allows the start of the file: the keyframe
# after the moved target still presents before the target.
FATE_PREROLL_SEEK-$(call DEMDEC, MOV, AAC H264) += fate-preroll-aac-mov-seek-interior
fate-preroll-aac-mov-seek-interior: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/h264/twofields_packet.mp4 -seekforw 1010000 -seekmin 0 -frames 3 -duration 0 $(PREROLL_OPT)

# A forward seek with an open upper bound: the first page presents closer to
# the target than the next one after the pre-roll.
FATE_PREROLL_SEEK-$(call ALLYES, CAF_DEMUXER OGG_MUXER OGG_DEMUXER OPUS_DECODER FILE_PROTOCOL) += fate-preroll-opus-ogg-landing-closer
fate-preroll-opus-ogg-landing-closer: CMD = seek_remux $(TARGET_SAMPLES)/caf/opus.caf ogg -seekforw 500000 -seekmin 0 -frames 1 -duration 0 $(PREROLL_OPT)

# The pre-roll declared once the header of the next link of a chain is read.
FATE_PREROLL_FFPROBE-$(call DEMDEC, OGG, OPUS) += fate-preroll-opus-ogg-chained-declared
fate-preroll-opus-ogg-chained-declared: CMD = run ffprobe$(PROGSSUF)$(EXESUF) -select_streams a:0 -count_packets -show_entries stream=nb_read_packets,seek_preroll -print_format compact $(TARGET_SAMPLES)/ogg-opus/chained-meta.ogg

# A seek on the video stream, just after a keyframe: the audio pre-roll
# still needs room.
FATE_PREROLL_SEEK-$(call DEMDEC, MOV, AAC H264) += fate-preroll-aac-mov-seek-video
fate-preroll-aac-mov-seek-video: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/h264/twofields_packet.mp4 -stream_id 0 -seekback 182000 -frames 4 -duration 3 $(PREROLL_OPT)

# A seek on the stream that starts later, close enough to its start that
# the seek targets it: the other stream is already past its own start.
FATE_PREROLL_SEEK-$(call ALLYES, MOV_DEMUXER MOV_MUXER AAC_DECODER FILE_PROTOCOL) += fate-preroll-aac-mov-seek-staggered
fate-preroll-aac-mov-seek-staggered: CMD = seek_staggered $(TARGET_SAMPLES)/gapless/102400samples_qt-lc-aac.m4a 1 -stream_id 1 -seekback 42500 -frames 4 -duration 3 $(PREROLL_OPT)

# A seek through the concat demuxer, which seeks in the file it reads.
FATE_PREROLL_SEEK-$(call ALLYES, CONCAT_DEMUXER MOV_DEMUXER AAC_DECODER FILE_PROTOCOL) += fate-preroll-aac-concat-seek
fate-preroll-aac-concat-seek: tests/data/samples/gapless/102400samples_qt-lc-aac.m4a
fate-preroll-aac-concat-seek: CMD = seek_concat $(SRC_PATH)/tests/preroll.ffconcat ../samples/gapless_102400samples_qt-lc-aac.m4a -seekback 530000 -frames 3 -duration 3 $(PREROLL_OPT)

# An inpoint on a video keyframe: the cut starts at that keyframe.
FATE_PREROLL_FFPROBE-$(call ALLYES, CONCAT_DEMUXER MATROSKA_DEMUXER H264_DECODER AAC_DECODER FILE_PROTOCOL PIPE_PROTOCOL) += fate-preroll-aac-concat-inpoint
fate-preroll-aac-concat-inpoint: CMD = printf "ffconcat version 1.0\nfile file:%s\ninpoint 3\n" $(TARGET_SAMPLES)/mkv/test7_cut.mkv | run ffprobe$(PROGSSUF)$(EXESUF) -protocol_whitelist pipe,file -safe 0 -auto_convert 0 -f concat -i pipe: -read_intervals %+\#4 -show_entries packet=stream_index,pts,flags:packet_side_data=skip_samples -print_format compact

# A seek close to the start of a stream whose start time is unknown.
FATE_PREROLL_SEEK-$(call DEMDEC, AAC, AAC) += fate-preroll-aac-adts-seek-start
fate-preroll-aac-adts-seek-start: CMD = run libavformat/tests/seek$(EXESUF) $(TARGET_SAMPLES)/aac/id3v2.aac -seekback 10000 -frames 2 -duration 3 $(PREROLL_OPT)

$(FATE_PREROLL_SEEK-yes): libavformat/tests/seek$(EXESUF)

FATE_SAMPLES_FFPROBE += $(FATE_PREROLL_FFPROBE-yes)
FATE_SAMPLES_AVCONV  += $(FATE_PREROLL_SEEK-yes)
FATE_SAMPLES_FFMPEG  += $(FATE_PREROLL_FFMPEG-yes)

fate-preroll: $(FATE_PREROLL_FFPROBE-yes) $(FATE_PREROLL_FFMPEG-yes) $(FATE_PREROLL_SEEK-yes)
