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

This is a stop-gap until the feature lands in Home Assistant Core
([home-assistant/core#196142](https://github.com/home-assistant/core/pull/196142),
feature request [discussion #5775](https://github.com/orgs/home-assistant/discussions/5775)).
The change itself is on the branch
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

## Install from the Marketplace

Home Assistant 2026.11 and newer (the Marketplace is the built-in successor of
HACS):

1. Settings → Marketplace → **Add from link**, enter
   `tioan/ha-group-first-available`, select **Add** (type **Integration** if
   asked). Adding a link needs the Marketplace's GitHub connection; it asks for
   it.
2. Open the repository, select **Install**. The dialog warns that this replaces
   the built-in group integration; confirm.
3. Restart Home Assistant (Settings → System → Repairs offers it).
4. Settings → Devices & services → Helpers → Create helper → Group → Media
   player group, set **Mode** to **First available**. Existing media player
   groups get the option in their settings.

To go back: uninstall it in the Marketplace and restart Home Assistant.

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
