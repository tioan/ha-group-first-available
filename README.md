# Group with first available media player mode

A copy of Home Assistant's built-in **group** integration with one addition:
media player groups get the option **Mode**.

- **All members** (`all`, default): current behaviour, commands go to all
  members.
- **First available** (`first_available`): the group uses the first member, in
  the listed order, whose state is not `unavailable` or `unknown` (`off` counts
  as available). State and supported features come from that member, and all
  commands, including `play_media` with `announce` and TTS, go to that member
  only. The attribute `first_available_entity_id` shows the selected member.

Use case: one announcement target per room that plays on exactly one speaker,
with a fallback when the preferred speaker is offline.

This is a stop-gap until the feature lands in Home Assistant Core. The change
itself is on the branch
[`tioan/core:group-media-player-first-available`](https://github.com/tioan/core/tree/group-media-player-first-available).

## Warning

- This custom integration **replaces the whole group integration**: sensor,
  light, switch, cover, … groups and old YAML groups all run on this copy.
  Home Assistant logs a warning about overriding a built-in integration; that
  is expected.
- Each release is built for **exactly one Home Assistant version** (see
  `hacs.json` and the release name). Before updating Home Assistant Core,
  update this integration to the matching release, or remove it. A copy from an
  older version can break on a newer core.
- Removing it turns `first_available` groups back into `all` groups; the
  built-in integration ignores the option.

## Install with HACS

1. HACS → menu → **Custom repositories** → add
   `https://github.com/tioan/ha-group-first-available`, type **Integration**.
2. Install **Group with first available media player mode**.
3. Restart Home Assistant.
4. Settings → Devices & services → Helpers → Create helper → Group → Media
   player group, set **Mode** to **First available**. Existing media player
   groups get the option in their settings.

YAML:

```yaml
media_player:
  - platform: group
    name: Kitchen announcements
    mode: first_available
    entities:
      - media_player.kitchen_sonos
      - media_player.kitchen_voice
```

## Rebuilding

`scripts/build.sh <ha-version> [<build-number>]` downloads the official
`homeassistant` wheel from PyPI (SHA256 checked), extracts the group
integration, applies `patches/first-available.patch`, merges the translations
in `overlay/` and writes `custom_components/group` and `hacs.json`.

```bash
scripts/build.sh 2026.12.0 1
```

If the patch no longer applies, rebase the change onto the new tag in a
`home-assistant/core` checkout and regenerate the patch from the group
directory:

```bash
git diff <tag> HEAD --relative=homeassistant/components/group > patches/first-available.patch
```

A weekly workflow opens an issue when a new Home Assistant release is out and
reports whether the patch still applies.

## License

Apache License 2.0, like Home Assistant Core. See `LICENSE.md` and `NOTICE`.
