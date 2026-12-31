# Decision Log

Lightweight ADRs (Architecture Decision Records). Each entry is **append-only**.
To reverse a decision, add a new entry that *supersedes* the old one.

Template:

```
## ADR-NNN: Title
- Date: YYYY-MM-DD · Status: Proposed | Accepted | Superseded by ADR-XXX
- Context: why a decision is needed
- Decision: what we chose
- Consequences: trade-offs, follow-ups
```

---

## ADR-001: Flutter as the single cross-platform framework
- Date: 2026-10-14 · Status: Accepted
- Context: The app targets Android phones, Android TV and the web. The existing
  repository scaffold and the original CRC spec already use Flutter.
- Decision: One Flutter codebase for all three targets. Native code only where
  required (Android TV manifest entries).
- Consequences: One language (Dart) and one test stack. The web build uses Flutter's
  renderer, so it is heavier than a hand-written site, which is acceptable for an app-like experience.

## ADR-002: Design-first, documented in the repository
- Date: 2026-10-14 · Status: Accepted
- Context: The app has several platforms, and the owner wants a clear audit trail.
- Decision: `docs/DESIGN.md` is the source of truth for behaviour. `docs/DECISIONS.md`
  records the reasons. `BACKLOG.md` is the ordered work queue. A PR that changes
  behaviour updates the design doc in the same PR.
- Consequences: Slightly more writing per change, but much easier onboarding and review.

## ADR-003: Newcomer guidance as the product's core
- Date: 2026-10-14 · Status: Accepted
- Context: Many rosary apps exist. Most assume the user already knows the structure.
- Decision: Every Rosary step carries a *guidance* sentence (what to do with the
  beads) in addition to the prayer text. Experienced users can turn guidance off.
- Consequences: More text to translate, so each new language costs more.

## ADR-004: Provider + ChangeNotifier for state; pure-Dart domain layer
- Date: 2026-10-14 · Status: Accepted
- Context: Small app and a small team. The spec allowed Provider or BLoC, and `provider` was
  already a dependency.
- Decision: `provider` for dependency injection and state. Rosary logic (sequence, mysteries,
  session) lives in `lib/src/domain` with no Flutter UI imports.
- Consequences: Low ceremony and fast unit tests. If state grows complex,
  revisit (Riverpod/BLoC) through a new ADR.

## ADR-005: Devotional content in JSON assets, UI strings in ARB
- Date: 2026-10-14 · Status: Accepted
- Context: Prayers are long, curated, public-domain texts. UI strings are short and
  change often.
- Decision: Prayers and mysteries go in `assets/data/*.json` with per-language maps. UI
  strings, including step guidance, go in gen-l10n ARB files.
- Consequences: Content can be reviewed by non-developers. Tests enforce key parity
  across languages, so a missing translation fails CI.

## ADR-006: 80-step Dominican Rosary with fixed bead mapping
- Date: 2026-10-14 · Status: Accepted
- Context: Local customs vary (Fatima prayer, intentions, closing prayers).
- Decision: Model the most common form described in DESIGN §4: Sign of the Cross, Creed,
  OF, 3 HM, GB, then 5 × (announce, OF, 10 HM, GB, Fatima), then Hail Holy Queen,
  closing prayer and Sign of the Cross. The bead map is fixed (61 positions).
- Consequences: Simple and testable. Optional prayers (St Michael, intentions for the
  Pope) are in the backlog as settings.

## ADR-007: Mysteries by weekday per *Rosarium Virginis Mariae* (2002)
- Date: 2026-10-14 · Status: Accepted
- Decision: Mon/Sat Joyful, Tue/Fri Sorrowful, Wed/Sun Glorious, Thu Luminous. The user
  can override. The clock is injected so tests are deterministic.

## ADR-008: Android TV in the same APK/AAB
- Date: 2026-10-14 · Status: Accepted
- Context: Separate TV apps double the release effort.
- Decision: One application ID. The manifest declares `LEANBACK_LAUNCHER`,
  `android.software.leanback` and `touchscreen` as *not required*, plus a TV banner.
  D-pad support is built with Flutter `Shortcuts`/`Focus`. These also give keyboard support on the web.
- Consequences: Play Console needs the TV form factor opted in and TV screenshots.

## ADR-009: GitHub Actions for CI/CD; Flutter pinned in pubspec
- Date: 2026-10-14 · Status: Accepted
- Decision: `subosito/flutter-action` reads `environment.flutter` from
  `pubspec.yaml`. Initial pin: **3.47.7** (Dart 3.13). The local SDK used for
  development must match. Workflows: `ci.yml` (PR gate), `deploy-web.yml`
  (GitHub Pages on `main`), `release.yml` (tags → signed AAB/APK on a GitHub
  Release). Dependabot keeps actions and packages current.
- Consequences: Bump the pin deliberately in a PR. CI then proves the upgrade.

## ADR-010: Trunk-based development on `main`
- Date: 2026-10-14 · Status: Accepted
- Context: The repository's only branch was `claude/new-session-sjsf1m`.
- Decision: Create `main` as the default and protected branch. Feature branches merge through
  PRs with CI green.
- Consequences: The GitHub default branch must be switched to `main` (one-time manual step).

## ADR-011: Web hosting on GitHub Pages
- Date: 2026-10-14 · Status: Accepted
- Decision: Deploy `build/web` with the official Pages actions, using `--base-href
  /CatholicPrayer/`. No server is needed because the app is fully static.
- Consequences: A custom domain can be added later (CNAME), which would change the base href to `/`.

## ADR-012: Release signing through GitHub secrets with debug fallback
- Date: 2026-10-14 · Status: Accepted; the release fallback is replaced by ADR-039
- Decision: Gradle reads `android/key.properties` when present. CI writes it from
  secrets. Without secrets, the release uses debug signing and the GitHub release is marked
  pre-release, so the pipeline works on day 1.
- Consequences: The upload keystore must be backed up outside GitHub. Losing it blocks
  Play updates unless Play App Signing is enabled (it is recommended).

## ADR-013: Public-domain prayer texts, one content file per language
- Date: 2026-10-14 · Status: Accepted
- Context: Some current liturgical translations are copyrighted, for example ICEL English
  and the AELF 2013 French *Notre Père*. Generating long fixed texts in one block
  also tripped an AI output filter during development.
- Decision: Ship traditional public-domain wordings (English "who art in heaven", French
  *vous* forms, traditional Spanish). Store them as one JSON file per language. If a
  text can't be sourced, a placeholder goes in, and the owner supplies the approved text.
  The owner can later replace any text with a version they hold rights to.
- Consequences: The wording is older in places. A parish or native-speaker review is
  tracked as C-02. Smaller files also make content review diffs easier.

## ADR-014: Public repository
- Date: 2026-10-14 · Status: Accepted
- Context: On the free GitHub plan, a private repository gets neither GitHub Pages
  (ADR-011) nor branch protection (ADR-010).
- Decision: Make `thejento/CatholicPrayer` public. History was scanned first and
  contained no secrets. `main` requires the three CI checks (strict, up to date),
  with no force-push or deletion. Pages publishes from GitHub Actions.
- Consequences: Code, content and commit author emails are public. Secrets must stay
  in GitHub Actions secrets and never be committed (`key.properties` and `*.jks` are
  git-ignored).

## ADR-015: Golden tests with the test font and a small tolerance
- Date: 2026-10-14 · Status: Accepted
- Context: Pixel tests are fragile across machines. Real fonts render differently per OS.
- Decision: Goldens use Flutter's default test font (glyphs drawn as boxes), so they
  check layout and colour, not typography. A comparator accepts up to 0.5 % differing
  pixels. Coverage: Home and the Rosary screen × 2 themes × phone/tablet/TV. CI
  uploads `failures/` diffs as an artifact.
- Consequences: An intentional UI change needs `flutter test --update-goldens test/goldens`
  in the same PR. They already caught the crucifix being clipped on TV.

## ADR-016: Android TV detection through a platform channel
- Date: 2026-10-14 · Status: Accepted
- Context: A TV reports about 960×540 dp, the same as a small tablet, so size alone can't
  trigger the 10-foot UI.
- Decision: `MainActivity` exposes `crc/device#isTelevision` (UI mode television, or the
  Leanback feature). Dart reads it once at startup into `DeviceProfile`, provided
  through `provider`. Any failure, and the web, means "not a TV".
- Consequences: No plugin dependency. Behaviour is unit-tested with a mocked channel.

## ADR-017: Brand assets generated from code
- Date: 2026-10-14 · Status: Accepted
- Decision: Icons, the TV banner and store graphics are rendered by a Dart script
  (`tool/render_icons_test.dart`) instead of being hand-made binaries.
- Consequences: The artwork is reviewable and reproducible. A designer can still
  replace the PNGs later; the script is then retired.

## ADR-018: Release signing key custody
- Date: 2026-10-14 · Status: Accepted
- Decision: A 4096-bit RSA upload key (alias `upload`, PKCS12, valid about 27 years) was
  generated on the owner's workstation in `~/.config/catholicprayer-signing/` (mode
  700/600, outside the repo). It was loaded into the four `ANDROID_*` Actions secrets.
  Certificate SHA-256: `00:C8:6F:F2:81:63:4D:A7:6C:A0:EA:5B:14:0F:8A:CC:43:C2:96:0D:C6:C4:8F:63:5E:B0:AF:50:9F:18:F1:94`.
- Consequences: The owner must back that folder up offline (password manager or
  encrypted drive). Enrol in Play App Signing at first upload, so a lost upload key can
  be reset by Google.

## ADR-019: Grouped Dependabot updates
- Date: 2026-10-14 · Status: Accepted
- Context: The first Dependabot run opened 9 separate PRs. `main` requires PRs to be up
  to date, so each merge forced the others to rebase and re-run CI. One AGP bump
  also failed on its own because it needed the Gradle bump from another PR.
- Decision: Group updates per ecosystem (GitHub Actions, pub, Android/Gradle). Each
  group opens at most one PR per run. Android build tooling always moves in one PR.
- Consequences: At most 3 dependency PRs per cycle. When a group PR fails, the whole
  group waits, so a failing update can be split out manually.

## ADR-020: Natural voice through pre-rendered open-source neural TTS
- Date: 2026-10-14 · Status: Accepted
- Context: The owner wants a smooth, non-robotic, open-source voice. Spoken texts are
  fixed and known in advance. Targets include Android TV and the web, where on-device voices
  vary widely.
- Options considered:
  - **Kokoro-82M** (Apache-2.0 weights; FR voice from SIWIS, CC BY 4.0 → credit
    required). Native EN/ES/FR voices; best graded EN voices `af_heart` (A) and `af_bella` (A−).
    Renders about 5× faster than real time on a laptop CPU, so the whole app renders in minutes.
  - **Chatterbox Multilingual** (MIT, about 0.5B). 23 languages, expressive, with emotion and
    pace controls. It needs PyTorch and around 3 GB of weights, and is much slower on CPU.
  - Qwen3-TTS / VoxCPM2 (Apache-2.0): promising, not sampled yet.
  - Piper: MIT engine, but each voice has its own dataset licence (some are research-only),
    and it sounds less natural. Rejected.
  - Coqui XTTS-v2, Fish Audio, Voxtral: non-commercial licences. Rejected.
  - On-device `flutter_tts`: inconsistent quality, especially on TV and web. Rejected as
    the main voice; it may serve as a fallback for user-added text later.
- Decision: render at build time and ship MP3 clips with a hash manifest, played with
  `just_audio`. After two rounds of blind listening (13 samples, then Bella blends), the owner chose
  **EN: Kokoro Bella**, **ES: Kokoro Dora** and **FR: Chatterbox built-in voice**. Bella was
  preferred overall, but blending her into ES/FR kept an English accent.
  Users can adjust playback speed (0.75×–1.25×) without a re-render.
  *French superseded by ADR-021.*
- Consequences: About 8 MB of audio for 3 languages. Any text edit requires a re-render,
  which CI enforces. Attribution for CC BY voices goes on a credits screen.

## ADR-021: French voice from a native speaker (Kyutai TTS)
- Date: 2026-10-17 · Status: Accepted · Supersedes the French part of ADR-020
- Context: Reviewing all recordings (C-04), the owner found the Chatterbox built-in French
  voice unusable: a strong English accent and frequent audio glitches. English and Spanish were fine.
- Options considered (16 samples, Hail Mary + a guidance line + the Creed, all native
  French speakers, each also transcribed by Whisper to catch dropped words or babble):
  - **Kyutai TTS 1.6B en/fr** (weights CC BY 4.0, code MIT), 8 LibriVox readers from
    CML-TTS (CC BY 4.0). Natural long-form speech; about 12× slower than real time on CPU.
  - **Chatterbox cloning a native reader** (MIT): accent fixed by the reference voice,
    glitch risk unchanged.
  - **Piper** (siwis, tom, upmc): steady, native, but flatter.
  - Kokoro Siwis had already been rejected in ADR-020's test.
- Decision: **Kyutai TTS with reader K2** (`cml-tts/fr/7400_2928_000100-0001_enhanced`,
  female), chosen by ear. Each clip is rendered whole, seeded (seed 42 + attempt) and retried
  when its speaking rate is implausible. Chatterbox is removed from the pipeline.
- Consequences: French renders take about an hour in CI, only when French text changes.
  Credits name Kyutai and the CML-TTS reader (CC BY 4.0). The SIWIS credit is dropped
  because no shipped recording uses it.

## ADR-022: Accessibility checks run in CI on every screen
- Date: 2026-10-17 · Status: Accepted
- Context: Newcomers include older people and people who use screen readers or large
  text. Manual audits drift as screens change.
- Decision: A widget-test suite visits every screen the way a person would, in both themes,
  and applies Flutter's Android tap-target (48 dp), labelled-tap-target and text-contrast
  guidelines. It also lays every screen out at 200 % text on a small phone, a sideways
  phone and a TV (where the 10-foot scale multiplies it to 260 %) and fails on any overflow.
  A screen-reader test checks that steps are announced (live-region heading) and that the
  bead drawing can be activated.
- Findings fixed: the bead drawing exposed an unlabelled tap target next to its labelled
  node (merged into one); step changes were not announced; the progress bar had no label.
- Consequences: Regressions fail CI. Automated checks cannot judge reading order or
  wording, so a real-device TalkBack pass stays a manual item (Q-05).

## ADR-023: Daily reminder with local, inexact weekly notifications
- Date: 2026-10-17 · Status: Accepted
- Context: F-12 asks for a daily nudge. The app has no server and no account, by design.
- Options considered: push notifications (needs a server and Firebase, against the privacy
  model; rejected); exact alarms (needs `SCHEDULE_EXACT_ALARM`, which Android 14 restricts
  and Play reviews; not worth it for a prayer reminder); local inexact notifications.
- Decision: `flutter_local_notifications` (BSD-3) with `timezone` and `flutter_timezone`.
  Seven weekly notifications (weekday + time) so each names that day's mysteries. Android
  phones only. Behind a `ReminderScheduler` interface so logic is unit-tested with a fake.
- Consequences: Two permissions (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`); core-library
  desugaring enabled in Gradle. Delivery can drift by a few minutes. Since version 23 the
  plugin needs `compileSdk` 37, so the app compiles against at least 37 (2026-12-05).

## ADR-024: Catholic, freely licensed Bible translations for the mystery passages
- Date: 2026-10-17 · Status: Accepted
- Context: The owner asked to show the Bible passage of each mystery. Texts must be public
  domain or openly licensed (ADR-013), and for a Rosary app the Annunciation should read
  "full of grace", as in the Hail Mary.
- Options considered: EN World English Bible Catholic (modern, but "highly favored one"),
  Douay-Rheims; FR Louis Segond 1910 (Protestant), néo-Crampon Libre; ES Reina-Valera 1909
  (Protestant, "muy favorecida"), modern free Spanish Bibles (same wording), Torres Amat
  (Catholic, 1825–1836, no ready-made digital edition).
- Decision: Douay-Rheims (EN), Torres Amat from the Wikisource transcription with the
  spelling modernized (ES, chosen by the owner), néo-Crampon Libre (FR). Passages are
  generated by a script from the sources and committed as JSON.
- Consequences: The French file is CC BY-SA 4.0 (credit on the licence page; excerpts are
  unmodified, except Luke 1:45, cut short in the source file and completed from the
  public-domain Crampon 1923 in `FIXES` of `tool/scripture/build.py`; a test checks that
  no verse is cut short). The Spanish modernization fixes a few transcription errors and is listed
  word by word, so it can be reviewed; it is part of the native-speaker review (C-02).

## ADR-025: Compute the liturgical calendar on the device
- Date: 2026-10-17 · Status: Accepted
- Context: F-14 asks the suggestion to follow the Church year, and the home screen should
  say where the day falls in it. The app works offline and has no server.
- Options considered: a bundled table of dates (needs yearly updates); an online calendar
  API (network, privacy); computing it from Easter, which fixes every moveable date.
- Decision: a pure-Dart `liturgicalDay(date)` for the General Roman Calendar (seasons,
  numbered Sundays, named days, colours), checked against known dates and over a century.
  Sundays of Advent and Christmas Time suggest the Joyful mysteries, Sundays of Lent the
  Sorrowful ones. Spanish uses Roman numerals for Sundays, as its liturgical books do.
- Consequences: Works for any year with no updates. National calendars (Epiphany and
  Ascension on Sunday in Canada and the United States, national saints) are not covered
  yet (F-21). The saint of the day (F-19) will build on the same engine.

## ADR-026: Saint of the day from a bundled General Roman Calendar
- Date: 2026-10-17 · Status: Accepted
- Context: The owner asked for the saint of the day. The app is offline and private.
- Options considered: an online API (network, availability); the Roman Martyrology (thousands
  of entries, modern translations under copyright); the General Roman Calendar (the saints the
  whole Church celebrates; dates and titles are facts, names written for this app).
- Decision: The General Roman Calendar as a Dart table (date, rank, feast of the Lord) with
  names per language in `assets/data/saints/`, and the precedence and transfer rules that
  matter in practice, on top of the liturgical calendar (ADR-025).
- Consequences: Many weekdays have no saint (the app then shows only the season). Names are
  part of the native-speaker review (C-02). National calendars come later (F-21).

## ADR-027: Link to Vatican News for the saint of the day
- Date: 2026-10-17 · Status: Accepted
- Context: The owner asked for details about the saint of the day and preferred a Church
  source to Wikipedia.
- Options considered: writing biographies (221 saints × 3 languages, risk of errors);
  Wikipedia (not a Church source, per-saint article matching); Vatican News "Saint of the
  day" (the Holy See's news service, one page per date in many languages).
- Decision: Link to the Vatican News page of the date in the app language, opened in the
  browser (`url_launcher`); show the address on TV. Explanations of seasons, colours,
  mysteries and ranks are short texts written for the app, in EN/ES/FR.
- Consequences: Reading about the saint needs a connection and leaves the app; the app
  itself still makes no network calls. If Vatican News changes its addresses, the check
  script shows it.

## ADR-028: Public-domain paintings from CC0 museum collections
- Date: 2026-10-18 · Status: Accepted
- Context: The owner asked for religious artwork during the Rosary, but not in the kid-friendly
  theme, and asked whether it would be a copyright issue.
- Options considered: Wikimedia Commons (works are public domain, but some photos come from
  museums that claim rights, such as Italian state museums for commercial use); museum
  open-access collections released as CC0 (no permission needed); commissioned art (cost).
- Decision: Old-master paintings only from CC0 / public-domain museum releases (National Gallery
  of Art, Cleveland Museum of Art, SMK). One per mystery, chosen by the owner; shown as a card on
  the mystery announcement in the classic theme (owner's choice over a faded background).
- Consequences: About 3 MB more in the app. The Transfiguration and Pentecost are prints because
  no CC0 painting exists in these collections; they can be swapped later if one is found.

## ADR-029: Mysteries-only mode as a second sequence
- Date: 2026-10-25 · Status: Accepted
- Context: The owner asked for an "advanced" mode that only tracks the mysteries, for people
  who know the prayers.
- Options considered: hide the prayer text but keep the 80 steps (still 80 taps); a separate
  screen; a second, shorter sequence driven by the same session, screen, voice and resume code.
  For the start and end: one card each, or nothing. For the decade: a tap counter, or none.
- Decision: A second sequence of 7 steps (`RosaryMode.mysteriesOnly`), chosen on the mystery
  picker and remembered. One summary card each for the opening and closing prayers, and no Hail
  Mary counter (owner's choices). The step model gains `covers` so a mystery highlights its whole
  decade on the beads.
- Consequences: No new texts to record: the summary cards are silent, and the mysteries reuse
  their announcement clips. Everything that walks the steps (voice, resume, progress, beads)
  works for both modes; a tap counter can be added later on the same step model.

## ADR-030: The classic theme follows the liturgical colour of the day
- Date: 2026-10-25 · Status: Accepted
- Context: The owner suggested that the adult (classic) look follow the liturgical period,
  while the kid-friendly look keeps its own attractive colours.
- Options considered: a third theme to choose; the season tinting both themes; the classic
  theme seeded with the day's colour, with a switch to turn it off. For the colour itself: the
  season and its named days (as on Home), or also the saint of the day.
- Decision: The classic theme is seeded with the day's colour from `liturgicalDay()` (on by
  default, switch in Settings). Kid-friendly is unchanged. Saints' days don't change the colour.
  White is drawn as gold, since a white seed gives a grey app.
- Consequences: Material's seeded palettes keep the contrast in every season (checked in the
  accessibility tests). The theme is computed when the app builds, so it changes with the day
  the next time the app is opened. Goldens are taken on a green (Ordinary Time) day.

## ADR-031: Background on the prayers, written for the app
- Date: 2026-10-27 · Status: Accepted
- Context: The owner asked for each prayer's history and typical use, as this is a teaching
  app, with the button in the library as well as in the Rosary.
- Options considered: quoting an existing source (public-domain sources such as the 1913
  Catholic Encyclopedia are long and dated); linking to a website (needs a connection, and a
  site the app doesn't control); short texts written for the app.
- Decision: Short original notes in three sections (origin, use, Scripture), stored apart from
  the public-domain prayer texts in `assets/data/prayer_notes/`. Legends are named as such.
  A separate page opened by an "About this prayer" button, in the library and on Rosary steps.
- Consequences: The owner reviews the English for facts and tone; Spanish and French join the
  language review (C-02). No new recordings. A prayer added to the library needs a note, or the
  content test fails.

## ADR-032: National calendars as differences from the general one
- Date: 2026-10-27 · Status: Accepted
- Context: Canada and the United States keep the Epiphany, Ascension and Corpus Christi on a
  Sunday and have their own saints (issue F-21). The app showed the universal dates only.
- Options considered: a full calendar per country; a list of differences applied on top of the
  General Roman Calendar. For the default: always general, or from the device's country.
- Decision: Each country lists only what differs from the general calendar, from its official
  proper calendar (Canada 2016, Prot. N. 32/16; USCCB). An entry with the id of a general
  celebration replaces it (new date or rank). The country follows the device until chosen in
  Settings. The Sunday transfers are rules in the temporal calendar. Civil days are left out.
- Consequences: Adding a country is a list of differences and its names in three languages.
  Proper calendars change from time to time (new saints), so the lists need an occasional
  check against the bishops' conferences. The US provinces that keep the Ascension on Thursday
  are not distinguished.

## ADR-033: Optional ending after the closing prayer, off by default
- Date: 2026-10-30 · Status: Accepted
- Context: Many people end the Rosary with the prayer to Saint Michael and with an Our Father,
  a Hail Mary and a Glory Be for the Pope's intentions (issue F-23). Neither is part of the
  Rosary itself, and the order varies from place to place.
- Options considered: always include them; one switch for both; two switches. Placement: before
  the Hail, Holy Queen or after the closing prayer.
- Decision: Two independent switches, off by default. Both go after the closing prayer, on the
  medal: the Holy Father's intentions first, then Saint Michael, then the last Sign of the
  Cross. The steps reuse the existing prayer kinds in the closing part, so the Our Father, Hail
  Mary and Glory Be reuse their recordings; only Saint Michael and four guidance lines are new.
- Consequences: The default Rosary is unchanged (80 steps). Changing the setting during an
  unfinished Rosary takes effect on the next one; a saved step number is clamped as before.

## ADR-034: A private prayer journal, without streaks, out of cloud backup
- Date: 2026-10-30 · Status: Accepted
- Context: F-13 asked for a private record of the Rosaries prayed, with open questions: a
  streak or not, export or backup, kid-friendly wording. Review r-09 noted that Android's
  default backup would upload the preferences, and so the journal, to Google Drive.
- Options considered: a streak counter, a calendar of days or a plain list; on or off by
  default; Android backup left on, off, or limited to device-to-device transfer.
- Decision: A plain list with one number, the Rosaries this month: no streak, because missing
  a day shouldn't feel like failing. Finished Rosaries are recorded automatically (the
  journal is on by default, with a switch in Settings); an intention can be added. Android
  cloud backup excludes all the app's data (`data_extraction_rules.xml`, `backup_rules.xml`);
  Android 12+ device-to-device transfer keeps it, as it stays among the person's own devices.
  The same words work in both themes, so the kid-friendly one has no separate wording.
- Consequences: Nothing about prayer ever leaves the person's devices, but a lost phone loses
  the journal. An export (a file the person keeps) could come later. Settings are no longer
  restored from a cloud backup either.

## ADR-035: go_router with hash addresses, the Rosary step left out of the URL
- Date: 2026-10-30 · Status: Accepted
- Context: On the web, refreshing the page went back to Home, and no link could point to a
  screen (issue W-02).
- Options considered: Navigator named routes or go_router; path addresses (`/library`) or hash
  addresses (`#/library`); putting the Rosary step in the address or not.
- Decision: go_router (Flutter's own package), with routes nested under Home so Back climbs
  to it. Hash addresses, because GitHub Pages has no fallback that would serve the app for
  `/CatholicPrayer/library`. Screens opened on top of others (`push`) also update the address
  (`optionURLReflectsImperativeAPIs`). The Rosary's step stays out of the address: the saved
  session (F-06) already remembers it, and an address that changed on every bead would fill
  the browser history.
- Consequences: Every screen can be linked and survives a refresh. Opening a screen goes
  through `context.push(Routes.…)`; a new screen needs a route in `routes.dart`. Path addresses
  would need a `404.html` copy of `index.html` on Pages.
## ADR-036: Chaplets on the Rosary's beads, starting with Divine Mercy
- Date: 2026-10-30 · Status: Accepted
- Context: I-01 suggested other bead prayers, the Divine Mercy Chaplet first. Its usual
  English, Spanish and French wordings come from modern translations of Saint Faustina's
  Diary, which are under copyright, while the app uses public-domain texts only (ADR-013).
- Options considered: a separate screen per chaplet, or the Rosary screen driven by another
  sequence; the published translations, or the app's own from the Polish original.
- Decision: The same screen, session, beads, guidance and voice, with a `Devotion` on the
  steps and a separate sequence; the bead positions are those of the Rosary. The texts are the
  app's own translations of the Polish original (Saint Faustina died in 1938, so it is in the
  public domain), in the traditional register of the other prayers ("Thee" in English,
  "vous" in French); the Trisagion is an ancient liturgical text. The chaplet isn't saved for
  later, so it never replaces an unfinished Rosary.
- Consequences: The wordings are close to, but not exactly, those people may know; the parish
  review (C-02) should look at them. Another chaplet needs its sequence, guidance lines, texts
  in three languages and recordings.

## ADR-037: Teaching pages as content files, linked where the choice is made
- Date: 2026-10-31 · Status: Accepted
- Context: The app's goal is to teach, but nothing explained the four sets of mysteries, the
  chaplet, the two ways to pray or the optional ending (issue F-33).
- Options considered: texts in the ARB files or in content JSON; one long page, or a list of
  topic pages; reachable only from Home, or also from the screens where each choice is made.
- Decision: One JSON file per language (`assets/data/learn/`), like the prayer notes: they are
  long texts, the app's own writing, and the parity test checks that every topic has the same
  sections in each language. A list of topics (`#/learn`) with one page each
  (`#/learn/<topic>`), so a link can point to one. Reachable from Home and from a **Learn
  more** button on each mystery card, under the mode choice and in Settings → End of the
  Rosary. Each page ends with a way to act on it (pray these mysteries, the chaplet,
  Settings). The texts are not read aloud.
- Consequences: A new topic needs its enum value, a page in three languages and its place in
  the list. The facts (dates, popes, the Diary) should be part of the parish review (C-02).

## ADR-038: Dated reminders for 12 weeks instead of weekly repeats
- Date: 2026-10-31 · Status: Accepted
- Context: ADR-023 scheduled seven weekly repeating notifications, each naming that weekday's
  mysteries. Their text was fixed when scheduled, so after Advent or Lent began, the Sunday
  reminder named the wrong mysteries until the app was opened (review r-12).
- Options considered: a text without the mysteries; one dated notification per day for some
  weeks, renewed when the app opens.
- Decision: 84 dated, non-repeating notifications (12 weeks), each naming its date's
  mysteries, renewed at every start. Well under Android's 500-alarm limit.
- Consequences: Someone who doesn't open the app for 12 weeks stops getting reminders. Old
  weekly repeats are cancelled at the first reschedule after the update.

## ADR-039: Releases only from main, approved by the owner, never debug-signed
- Date: 2026-11-01 · Status: Accepted
- Context: Any `v*` tag on any commit started a signed release with the repository's signing
  secrets, and without the secrets a debug-signed pre-release was still published (reviews
  r-01, r-08). Once Play uploads exist (O-11), that path reaches real users.
- Options considered: keep one job and add checks; split the workflow into jobs with
  separate rights; GitHub settings (tag ruleset, environment with reviewers) or none.
- Decision: Three jobs. *verify* (read-only) checks the tag is a version on a commit of
  `main` and runs the tests, before any secret. *build* runs in the `release` environment,
  which requires the owner's approval and holds the signing secrets; it fails if they are
  missing, Gradle refuses the debug key (`REQUIRE_RELEASE_SIGNING`), and the APK's
  certificate is checked. *publish* alone has `contents: write` and only uploads the
  files. A tag ruleset lets only the owner create, move or delete `v*` tags. The Gradle
  wrapper is validated and its distribution hash pinned.
- Consequences: Every release waits for a click in the Actions tab. PR builds keep the debug
  fallback. Updating Gradle means updating `distributionSha256Sum` too.
## ADR-040: Workflows with pinned actions, least rights per job, no self-approved CI
- Date: 2026-11-01 · Status: Accepted · Changes the CI approval part of ADR-020
- Context: The security review found actions referenced by movable tags (`@v7`), the
  checkout's write token left in `.git/config` while third-party code ran (r-02), the
  Pages rights given to the build job too (r-07), and `render-audio.yml` running the
  branch's code with write rights, putting step outputs straight into shell and approving
  its own CI runs (r-03).
- Options considered: for the actions, tags or full commit SHAs. For render-audio, keep the
  self-approval; a GitHub App token or personal token so the bot's push starts CI normally;
  or let the owner approve the held run.
- Decision: Every action is pinned to a full commit SHA with its version as a comment;
  Dependabot updates both, and a CI step fails on an unpinned `uses:`. Checkouts don't keep
  the token (`persist-credentials: false`), except the one job that pushes. Write rights
  are given per job: only `deploy` in `deploy-web.yml` can write to Pages.
  `render-audio.yml` is split in two. `render` has read-only rights, passes values through
  `env:` and accepts only plain language codes. `commit` runs none of the branch's code: it
  checks that the files are only clips and the manifest, then commits them. The workflow no
  longer approves CI runs: the owner clicks **Approve workflows to run** once on the PR.
  An App token can replace the click later, if it becomes a burden.
- Consequences: One click per content PR whose clips were rendered. A new action goes in
  with its SHA and version comment, or CI fails.

## ADR-041: Every build download pinned by hash or fixed revision
- Date: 2026-11-01 · Status: Accepted
- Context: The voice, Bible and painting tools download what ends up in the app, and none of
  it was checked (review r-04). The Kokoro files had no checksum and a fixed cache key.
  Python packages had no versions. `--extra-index-url` let pip take a package from either
  index, the way the 2022 `torchtriton` attack worked. Kyutai loaded whatever Hugging Face
  served that day, and the museum images were decoded unchecked.
- Options considered: for packages, version pins only, or versions with hashes; for the
  web sources, hashes, or fixed revisions where the content is generated on each request.
- Decision: Python packages are locked with hashes in `tool/tts/requirements/` and installed
  with `--require-hashes --no-deps`. `lock.sh` resolves all of them together, so the groups
  agree, and takes only versions at least two weeks old. torch comes only from the PyTorch
  index, everything else only from PyPI. `tool/tts/models.json` holds the Kokoro files'
  SHA-256 and the Kyutai model and voice commits, and the cache keys include them. The eBible
  archives and the paintings are checked by SHA-256. The Wikisource pages are read at fixed
  revisions, because the API's HTML carries a timestamp. Each pin was taken from a download
  that rebuilt the committed files: the Bible texts and paintings came out identical, and
  the Kokoro clips the same length.
- Consequences: An upstream change stops the build with the old and new hash. Someone looks
  at the new file, then updates the pin. Updating packages means running `lock.sh` (it needs
  `uv`).

## ADR-042: Security scanning with free, pinned tools; fix before accepting
- Date: 2026-11-04 · Status: Accepted
- Context: The security review (r-16) found that CI had no SAST and no vulnerability or
  secret scanning. The repository is public on a personal account, so GitHub's code
  scanning is free, and the owner wanted no running cost. A first version of this work
  (branch `ops/security-scanning`, 2026-10-27) waited for r-02, r-03, r-07 and r-09.
- Options considered: CodeQL default setup only (one click, but no Dart, Android or workflow
  depth); paid platforms (Snyk, Semgrep AppSec Platform, Socket); open-source scanners in
  CI, reporting to GitHub code scanning. For a vulnerable package held back by another:
  accept the advisory, or force the fixed version.
- Decision: Open-source scanners in CI, each uploading SARIF to code scanning. On every PR:
  OSV-Scanner (pub and every Python lock), gitleaks, zizmor, Semgrep with project Dart
  rules, Ruff `S` rules and mobsfscan. CodeQL advanced setup covers Actions and Python,
  Scorecard runs on `main`, and MobSF scans the APK weekly and on tags, with a reviewed
  list of accepted high findings. The scanners are hash-locked (`tool/security/lock.sh`)
  and the actions pinned by SHA, so the security jobs don't add the supply-chain risk they
  look for. A known vulnerability is fixed first: `overrides.txt` forces the fixed version
  past a package's own pin, with the reason, and the tool is run to check it. Only when that
  isn't possible is the advisory accepted in `osv-scanner.toml`, with the reason and an
  expiry date. Today: semgrep's `mcp`, `pyjwt` and OpenTelemetry, and moshi's `aiohttp`,
  are overridden. torch's advisories are accepted, because they need a malicious checkpoint
  and an override would lose the PyTorch CPU index.
- Consequences: No cost while the repository stays public. If it goes private, code and
  secret scanning become paid GitHub add-ons. Dart has no CodeQL support and no public
  Semgrep rules, so Dart coverage is the project's own rules plus `flutter analyze`.
  Dependabot can't update the overridden scanner lock, so the owner or Claude runs
  `lock.sh`. Accepted findings are looked at again when they expire or their reason stops
  holding.

## ADR-043: The web app loads nothing from other sites
- Date: 2026-11-04 · Status: Accepted
- Context: The app promises no network calls and no tracking, but the web build loaded
  CanvasKit from `www.gstatic.com` and Roboto from `fonts.gstatic.com` on every visit (review
  r-06). Every visitor's address went to Google with the fact that they opened a prayer app,
  which is sensitive data under the GDPR (religious belief). The page also had no Content
  Security Policy.
- Options considered: keep the CDN for speed; self-host the engine but keep downloading
  fonts; self-host everything and enforce it.
- Decision: Self-host everything, and check it. Web builds use `--no-web-resources-cdn`.
  Roboto is bundled as an app font, built from Google's source at a pinned commit and cut to
  the characters the texts use. The engine's fallback-font URL points at the app's own site.
  `index.html` sets a strict CSP and `no-referrer`. CI checks the build in a headless browser
  (no request outside the site, no CSP violation, no fallback font), and a test checks the
  font has every character of the texts.
- Consequences: The site is about 7 MB bigger, and the first visit loads CanvasKit from
  GitHub Pages rather than Google's cache. The APK grows by about 400 KB of fonts. A new
  character in a text, or a new language, needs its range added to `build_fonts.py`; the
  test says which one. A new kind of resource (another site, a web worker) must be added to
  the CSP on purpose.

## ADR-044: The Jesse Tree by the days of Advent, with late Advent's Gospels fixed
- Date: 2026-12-02 · Status: Accepted
- Context: The owner asked for a Jesse Tree during Advent (issue I-04, #95): one figure a day
  with a reading, a symbol and a prayer, counted by the days of Advent (22 to 28, depending
  on the year), as a separate devotion, with a daily reminder and drawn symbols. Jesse Tree
  booklets mostly use a fixed list for 1-24 December, which doesn't fit a calendar that starts
  on the First Sunday of Advent.
- Options considered: a fixed list of 28 that drops figures in short years; one of 22 that
  doubles up in long years; a split list. For the readings in Spanish (the Torres Amat's Old
  Testament isn't transcribed online): the Reina-Valera 1909 (public domain, Protestant,
  "Jehová"), the Biblia en Español Sencillo ("una joven" in Isaiah 7:14), the Santa Biblia
  libre para el mundo (public domain, with the deuterocanonical books, "la virgen", "Yahvé"),
  or the reference only. For God's name in the Old Testament: keep the translation's
  "Yahweh"/"Yahvé", or render it "the Lord".
- Decision: **17-24 December are fixed** and follow the Gospels of that week's weekday
  Masses (the genealogy, Joseph, Zechariah, Mary, Elizabeth, the Magnificat, John, Jesus),
  so the last week always lines up with the liturgy and Christmas Eve is Jesus. The **20 Old
  Testament figures** fill the First Sunday of Advent to 16 December (14 to 20 days); when
  there are fewer days, ranked pairs that tell one story share a day (Moses and the Passover
  first). The rule is pure Dart (`domain/jesse_tree.dart`) and tested for 2020-2060.
  Spanish Old Testament readings come from the **Biblia libre para el mundo** (owner's
  choice), credited per reading and on the licence page. **God's name is rendered "the
  Lord"** (owner's choice), as the Church asked in 2008 and as the Douay-Rheims does: an
  explicit list of rules in `tool/scripture/build.py` (the article joined to a preposition,
  *Seigneur Dieu* for Adonai YHWH, no article when God is addressed), and the build stops if
  the name is left anywhere. The néo-Crampon excerpts are therefore adapted, which its
  CC BY-SA licence allows with a note; the note is under each reading and on the licence
  page. Symbols are the app's own line drawings, as SVG path data drawn in the theme's
  colours (no image files, no new package). Texts are content JSON like the Learn pages
  (ADR-037); the reminder adds one line in Advent.
- Consequences: The eBible sources were republished since ADR-041, with new hashes; the
  mystery passages were checked unchanged before re-pinning. The Biblia libre is a draft that
  is still being revised: its hash pin stops the build when it changes, and the new text must
  be reviewed. The figures' texts and the Spanish and French choices belong in the
  native-speaker review (C-02).

## ADR-045: On TV, up/down follow reading order, focus is always visible, Home and the picker are tiled
- Date: 2026-12-31 · Status: Accepted
- Context: The owner tried the app on a Google TV Streamer (T-05) and got stuck. In the mystery
  picker the radio group kept up/down to cycle through the four sets, so Start was out of reach.
  During the Rosary, up from Next landed on the screen's own key handler, which covers the whole
  screen, so the read-aloud button was out of reach. The settings slider kept up/down. Focus was
  barely visible, and some long texts (About today, the Litany) could not be scrolled.
- Options considered: fix each screen with geometric (directional) focus moves; move by
  reading order; scroll the page when the next control is far away.
- Decision: On TV (`TvNavigation`, `ui/tv_navigation.dart`) **up/down move to the next or
  previous control in reading order** and stop at the ends; left/right stay geometric for
  controls side by side (the Rosary keeps them for Back/Next outside its app bar). Geometry
  alone was unreliable with an app bar, a fixed bottom bar and lists longer than the screen:
  down from the back arrow jumped straight to Start. The app runs in **directional navigation
  mode**, so sliders only take left/right. Each kind of control gets a **4 px focus ring** in the
  text colour and a stronger tint. Long texts use **`TvReadable`** blocks, the pattern the Learn
  and Bible screens already had; scrolling the page by itself was tried and dropped, as it could
  leave focus on a control scrolled off screen. Screens are checked by a test that walks them
  with the four arrows (`test/helpers/dpad.dart`): every control reachable, and from every
  control back to all the others.
  After trying it, the owner found the single column odd on a TV and asked for smaller, tiled
  buttons: on TV only (owner's choice), **Home and the picker are tiled** and there up/down
  move by position (`TvGrid`), since everything fits on screen; **Select on a set starts it**
  (owner's choice). Every move scrolls the focused control on screen: moving by reading order
  doesn't by itself, and up from the picker's old bottom bar landed below the fold.
- Consequences: Phones, tablets and the web keep their layout and behaviour (radio group
  arrows, no ring). The TV picker has no *Start* and no radio buttons: the tile is the choice.
  The TV goldens show the ring and the tiles; the picker has goldens of its own.

