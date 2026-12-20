# warcry_module_tests

<p align="center"><img src=".github/readme/card.png" width="100%" alt="Warcry voice module tests for Blazium Engine"></p>

**Warcry voice:** Opus voice chat client that talks to a Warcry server over ENet.

Main classes: `WarcryClient`.

## Watch it run

<a href="https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-warcry-walkthrough.mp4"><img src=".github/readme/results.png" width="100%" alt="The Warcry voice tests running on Blazium 0.9.83"></a>

Recorded on 2026-12-19 with the released Blazium 0.9.83 editor for Windows (Godot 4.8 line): **14 tests run, 119 checks passing, 3 failing.** [Watch the walkthrough](https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-warcry-walkthrough.mp4) (27 s). It shows the test files, the code of one test and the real run, with nothing typed by hand.

> **Known issue:** Three asserts fail on 0.9.83: an ENet port check, `user_joined` firing 8 times where 2 are expected, and orphan nodes left after the state and audio test. The rest pass.

Run the same tests yourself from this folder. The [Blazium CLI](https://blazium.app/download/cli) downloads the exact editor version and gives you its path, so you test on the same build as the recording:

```bash
blazium-cli install 0.9.83
"$(blazium-cli editors path 0.9.83)" --headless --editor --path . -s run_tests.gd
```

In PowerShell:

```powershell
blazium-cli install 0.9.83
& (blazium-cli editors path 0.9.83) --headless --editor --path . -s run_tests.gd
```

To try another build, install it by version number (`blazium-cli install <version>`) and pass that number to `editors path`. `blazium-cli editors` lists what you have installed.

`--editor` is needed because the module registers editor-only classes.

Autowork test suite for the Blazium `warcry` module (`modules/warcry`).

## Supported Engine Branches

- `blazium_4.8`

## Test Coverage

| Test Suite | Target Classes | Coverage Highlights |
|---|---|---|
| `tests/test_warcry_singleton_and_settings.gd` | `WarcryClient`, `WarcryEditorPlugin` | ClassDB registration, `Warcry` Engine singleton, full method API surface, all 7 signals (`connected`, `disconnected`, `server_state`, `user_joined`, `user_left`, `error`, `authenticated`), `blazium/warcry/*` project settings defaults & round-trip |
| `tests/test_warcry_state_and_audio.gd` | `WarcryClient` | Mute/deaf/push-to-talk speaking state, `master_volume` clamping `[0.0, 2.0]`, 48 kHz `AudioStreamGenerator` via `get_playback_stream()`, `setup_audio_io()` bus/node creation & idempotency, `set_capture_effect()`/`set_playback()` setters |
| `tests/test_warcry_offline_and_server_state.gd` | `WarcryClient` | Disconnected defaults, `poll()` safety without live server, offline `authenticate`/`join_channel`/`leave_channel`/`set_user_preference` error paths, invalid host connect handling, `_apply_server_state()` array & incremental roster updates with `user_joined`/`user_left` signals |
| `tests/test_warcry_live.gd` | `WarcryClient` | Env-var gated (`WARCRY_TEST_URL`, `WARCRY_TEST_TOKEN`) live server connection, authentication, channel join/leave, and disconnect flow (marked `pending` when unset) |

## Running Locally

```bash
blazium --headless --editor --path . -s run_tests.gd
```

With JUnit output:

```bash
blazium --headless --editor --path . -s run_tests.gd --aw-junit=results/junit.xml
```

### Enabling Live Server Tests

Set `WARCRY_TEST_URL` (`host:port`) and optional `WARCRY_TEST_TOKEN` / `WARCRY_TEST_USER`:

```bash
WARCRY_TEST_URL=127.0.0.1:27015 WARCRY_TEST_TOKEN=secret blazium --headless --editor --path . -s run_tests.gd
```
