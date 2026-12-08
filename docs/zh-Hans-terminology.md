# Simplified Chinese Operator Terminology

This iOS self-use catalog uses DJI's Pocket terminology for matching camera
operations, not literal word-for-word translation. English remains available.
This is not an official DJI translation or a claim that Mimo has all of this
app's monitor tools.

## References

Reviewed on 2026-12-09:

- [DJI Pocket gimbal mode guide](https://support.dji.com/help/content?customId=01700043747&lang=zh-CN&paperDocType=ARTICLE&re=CN&spaceId=17)
- [DJI Osmo Pocket 3 Chinese user manual](https://dl.djicdn.com/downloads/DJI_Osmo_Pocket_3/UM/20250826/DJI_Osmo_Pocket_3_User_Manual_v1.0_chs.pdf),
  camera axes, exposure, focus and gimbal sections. Pocket 3 is a terminology
  reference only; its capability list is not applied to Pocket 4 Pro.

## Decisions

- Gimbal yaw/pan uses the pan-axis term, not the aircraft navigation term.
- Follow, tilt lock and recenter use Pocket's default stabilization, tilt-lock
  and gimbal-recenter terminology.
- Head tracking is this app's experimental AirPods feature. Its calibration
  action sets a reference heading; it does not lock the user's head.
- Exposure, shutter, white balance, focus and aperture use standard camera terms.
- Look means a LUT look, not the interface theme. Active link means the current
  live connection, not a connection attempt.
- Pairing instructions request camera confirmation without assuming a particular
  firmware button's exact text.
- Gimbal choices translate only in their enum-backed presentation adapter.
  Selection still dispatches the original enum value. Generic option drums,
  device names, networks, filenames and unknown capture values remain verbatim.
- ISO, AF-C, AF-S, EV, LUT, codec names and numeric values are retained where
  they are technical readouts rather than prose.

Resource tests retain English source values and validate argument types and
positions. Hosted tests check translated capture vocabulary and an unknown
value named Continue that must not become a translated action.
