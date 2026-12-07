# Pictogram attribution

The symbols in this folder are from **ARASAAC** (Centro Aragonés para la
Comunicación Aumentativa y Alternativa), published by the Gobierno de Aragón.

- Source: https://arasaac.org
- Author: Gobierno de Aragón (ARASAAC)
- Licence: Creative Commons **BY-NC-SA 4.0**
  https://creativecommons.org/licenses/by-nc-sa/4.0/

This means the symbol images may be used and modified for **non-commercial**
purposes, provided that ARASAAC is credited and any derivative work is shared
under the same licence. The pictograms are bundled with the app and are never
downloaded at runtime, so the app keeps working offline.

Attribution is shown inside the app under **Settings → Pictograms**. Keep this
file and that notice with any copy of the app or of these images.

## File naming

Each file is named after the `buttons.icon_name` value it represents
(for example `want.png`). The mapping between slugs and ARASAAC search terms
lives in `tool/pictograms.json`; run `tool/fetch_pictograms.ps1` to refresh the
folder and regenerate `lib/core/assets/pictogram_assets.dart`.

The pictograms were replaced one-for-one from the ARASAAC search results for the
Spanish keyword; a caregiver can change any of them from the board editor.
