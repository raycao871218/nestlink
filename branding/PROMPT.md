# NestLink icon provenance

The current `nestlink-icon.png` is a mechanical crop and resize of the exact short, round yellow chicken in the user-supplied `design/approved-home-reference.png`. It is an opaque square image. The earlier generated candidate and its prompt remain in [icon-yellow-chicken-candidate.md](icon-yellow-chicken-candidate.md).

The iOS AppIcon is a mechanical size derivative. Run `python tools/extract_approved_artwork.py` and then `python tools/generate_app_icons.py` to reproduce it. Android (minSdk 26) uses only the adaptive icon; its Android 13 themed-icon layer is the monochrome chicken silhouette in `drawable/ic_launcher_monochrome.xml`. Android notifications use the system icon.

Android's header, adaptive foreground and Android 12+ splash now use `app/src/main/res/drawable-nodpi/chicken_cutout.png`, a transparent cutout made with the built-in imagegen tool from the former `chicken_launcher.png`, then downscaled to 640×640 (largest use: the Android 12 splash, about 576 px at xxxhdpi) and reduced to a 256-color palette (33 KB, from 941 KB). The edit requested removal of only the cream backdrop while preserving the round yellow chicken, brown outline, red comb, orange feet, pose and colors, with transparent margins and no added shadows or frame. The previous opaque Android chicken drawables (`approved_chicken`, `chicken_launcher`, `chicken_badge`) and the unused `nest_mascot` were removed, along with the unused notification silhouette and unused iOS image sets; the source crop remains in `design/approved-home-reference.png` and iOS `ApprovedChicken`. The adaptive foreground and splash apply separate safe insets to keep the chicken within system icon masks.

The button's original power and Chinese lettering fragments remain unchanged on disk. Android renders their dark strokes with a color filter that removes the baked-in yellow matte, allowing the same button texture and pressed ripple to show through beneath all three fragments.

The warm hand-drawn UI concept and exact image-generation prompt are in [the design folder](../design/yellow-chicken-ui-concept.md). Runtime controls remain native code, not images of screens.
