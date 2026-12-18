# Store release setup — English Coach (`org.elwazir.englishcoach`)

Follows the same pipeline as `anubisland/Weekly-Schedule` (`deploy-play.yml`,
`docs/RELEASE_SETUP.md` there): a dispatch-only Linux workflow builds a signed
AAB, attaches it as an artifact, and uploads it to Play with a service account.

## Signing

The upload key is created by `node scripts/make-keystore.mjs` into
`~/.config/english-coach/` (dir `700`, files `600`), never in the repo.
**Back it up to your password manager** — under Play App Signing a lost upload
key can be reset through Play support, but it is slow.

CI gets it from these repository secrets (same names as Weekly-Schedule), set
from the files without putting a value on a command line:

```bash
cd ~/.config/english-coach
base64 -i release.keystore | gh secret set ANDROID_KEYSTORE_BASE64 -R anubisland/english-coach
sed -n 's/^storePassword=//p' keystore.properties | tr -d '\n' | gh secret set ANDROID_KEYSTORE_PASSWORD -R anubisland/english-coach
sed -n 's/^keyPassword=//p'   keystore.properties | tr -d '\n' | gh secret set ANDROID_KEY_PASSWORD -R anubisland/english-coach
sed -n 's/^keyAlias=//p'      keystore.properties | tr -d '\n' | gh secret set ANDROID_KEY_ALIAS -R anubisland/english-coach
```

`PLAY_SERVICE_ACCOUNT_JSON` — the JSON key of a Google Cloud service account
invited in Play Console → Users and permissions with "Release to testing
tracks" on this app. The account used for Weekly-Schedule can be reused:
invite the same service account to this app.

Local AAB build: `npm run aab` (needs JDK 21 and the Android SDK).

## Versioning

`versionName` comes from `APP_VERSION` in `views/settings.js` (mirrored in
`package.json`); `versionCode` is the commit count, so every release from a
newer commit is accepted. CI checks out full history for this.

## First release on Google Play (manual, once)

Play does not accept the first release of a new app through the API.

1. Play Console → **Create app**: name "مدرب الإنجليزية — English Coach",
   default language Arabic, App, Free.
2. **App content**: privacy policy URL `https://english.elwazir.org/privacy.html`;
   Ads: no; App access: all functionality available without login;
   Content rating questionnaire (Education, no user-generated sharing);
   Target audience (13+ recommended — the optional reviewer sends text to a
   third-party AI service); Data safety: see below.
3. **Store listing**: texts below, icon `android-res/play-store-512.png`,
   a 1024×500 feature graphic, and at least 2 phone screenshots.
4. Actions → **Deploy Android to Google Play** → `build_only: true`. Download
   `android-release-aab` from the run and upload it in Play Console →
   Testing → Internal testing → Create release. Accept Play App Signing.
5. After that, run the workflow with `build_only: false` for later releases.

### Data safety answers

- Data collected: **App activity → other user-generated content** (learning
  progress) — only when the user turns on sync; optional; not shared; encrypted
  in transit; deletable by turning sync off.
- Writing review sends user text to Anthropic with the user's own key — declare
  "Messages / other user-generated content", shared with a service provider,
  optional.
- No location, contacts, identifiers, ads or analytics.

### Store listing text

**Short description (ar):** تعلّم الإنجليزية من الصفر حتى C2 — مفردات ونطق
وقواعد وكتابة، بلا حساب ولا إعلانات.

**Short description (en):** Learn English from A1 to C2 — vocabulary,
pronunciation, grammar and writing. No account, no ads.

**Full description (ar):** مدرب الإنجليزية تطبيقٌ لتعلّم الإنجليزية للناطقين
بالعربية: دروسٌ مرتّبة على مستويات CEFR من A1 إلى C2، ومراجعةٌ متباعدة
للمفردات، ونطقٌ بصوت جهازك، وتمارين قراءة وكتابة ومحادثة. يعمل دون اتصال،
ويحفظ تقدّمك على جهازك، ويمكنك مزامنته بين أجهزتك برمزٍ خاصّ دون حساب.

**Full description (en):** English Coach teaches English to Arabic speakers:
lessons ordered by CEFR level from A1 to C2, spaced-repetition vocabulary,
pronunciation with your device's voice, and reading, writing and conversation
practice. Works offline, keeps progress on your device, and can sync between
your devices with a private code — no account needed.

## App Store (iOS) — not wired yet

The org's Apple Developer team (`ZXSD6AFDVH`, used by Noor- and
Weekly-Schedule `build-ios.yml`) can publish this app, but this repo has no iOS
target yet, and pronunciation uses a native Android bridge
(`android-src/TtsPlugin.java`) that would need an iOS counterpart. Steps when
ready: add `@capacitor/ios`, port the TTS bridge, register the bundle ID
`org.elwazir.englishcoach` and create the App Store Connect app record, then
copy Weekly-Schedule's `build-ios.yml` (dispatch-only — macOS bills 10x on
private repos) with `BUILD_CERTIFICATE_BASE64`, `P12_PASSWORD`,
`PROVISIONING_PROFILE_BASE64` secrets.
