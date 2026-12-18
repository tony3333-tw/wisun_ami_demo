# Changelog

All notable changes to this project are listed here.
Format follows Keep a Changelog; versions follow ROADMAP.md.

## [Unreleased]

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
