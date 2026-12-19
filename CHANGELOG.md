# Changelog

All notable changes to this project are listed here.
Format follows Keep a Changelog; versions follow ROADMAP.md.

## [Unreleased]

## [0.0.4] - 2026-12-19
### Added
- wisun_ami_decode: payload v1 -> #reading{} record, eunit tests
  (including a real captured packet).
- wisun_ami_mqtt: emqtt connector (connect, 5 s retry, last will);
  publishes readings to ami/rx/<addr> as JSON, ami/status retained.
- emqtt 1.16.1 from git (no QUIC), gun 2.1.0, cowlib 2.13.0, as in
  wisun_mesh_demo.
- README: how it works (fake nodes -> UDP -> decoder -> MQTT).
### Changed
- Layout: two rebar3 projects (wisun_ami, wisun_ami_store) like
  wisun_mesh_demo, instead of one umbrella.
- MQTT prefix ami/ instead of wisun/ami/, so the two demos never mix.
- wisun_ami_udp decodes and publishes each reading.

## [0.0.3] - 2026-12-19
### Added
- wisun_ami_udp: gen_server receiving node packets on [fd00::1]:7890;
  logs source address, port and raw payload.
- wisun_ami_sup starts wisun_ami_udp; rebar3 shell boots wisun_ami.

## [0.0.2] - 2026-12-19
### Added
- wisun_ami_fake: three fake nodes (fd00::11-13) send a reading every 5 s
  from port 7889 to [fd00::1]:7890 (ports from Amiccom SDK examples/udp).
- Provisional 11-byte payload: Version, Seq, EnergyWh, VoltDv, CurrentMa.

## [0.0.1] - 2026-12-19
### Added
- Repo setup: Win11 clone symlinked into WSL2, .gitattributes (LF),
  STATUS.md pilot plan, .tool-versions (erlang 27.3.4.3, lfe, rebar),
  rebar3 skeleton with apps wisun_ami and wisun_ami_store.
