# warcry_module_tests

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
