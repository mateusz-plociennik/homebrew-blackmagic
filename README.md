# homebrew-blackmagic

This Homebrew tap installs Blackmagic Design software. It downloads the installers from the
official Blackmagic download endpoints. You do not use the Blackmagic web download form.

All casks have the prefix `blackmagic-`. Thus, the tokens do not collide with homebrew-cask, and
you can type `blackmagic-` and press TAB to see all casks.

## Disclaimer

This tap is unofficial and independent of [Blackmagic Design](https://www.blackmagicdesign.com/).

Developed entirely from publicly accessible web forms and standard network requests, this tap
mimics basic browser downloads. It does not circumvent registration, software licensing, or payments. 
All official Blackmagic Design licensing terms apply.

## Install

1. Add the tap:

   ```sh
   brew tap mateusz-plociennik/blackmagic
   ```

2. Trust the tap. Homebrew does not load casks from a third-party tap until you trust it:

   ```sh
   brew trust --tap mateusz-plociennik/blackmagic
   ```

3. Install a cask:

   ```sh
   brew install --cask mateusz-plociennik/blackmagic/blackmagic-ethernet-switch
   ```

## Casks

| Cask | Product | Description |
|---|---|---|
| `blackmagic-atem-switchers` | ATEM Switchers | Utility for setting up and updating ATEM Switchers |
| `blackmagic-audio-monitor` | Blackmagic Audio Monitor | Utility for configuring and updating Blackmagic Audio Monitor hardware |
| `blackmagic-camera` | Blackmagic Camera | Camera setup utility and RAW tools for Blackmagic cameras |
| `blackmagic-camera-prodock` | Blackmagic Camera ProDock | Utility for updating and managing Blackmagic Camera ProDock |
| `blackmagic-cintel` | Blackmagic Cintel | Software for operating Blackmagic Cintel film scanners |
| `blackmagic-cloud-store` | Blackmagic Cloud Store | Utility for setting up Blackmagic Cloud Store network storage |
| `blackmagic-control-for-arduino` | Control for Arduino | Updater and Arduino library for the Blackmagic 3G-SDI Shield |
| `blackmagic-converters` | Blackmagic Converters | Utility for updating and managing Blackmagic converters |
| `blackmagic-davinci-resolve` | DaVinci Resolve | Color grading, editing, visual effects and audio post production suite |
| `blackmagic-davinci-resolve-lite` | DaVinci Resolve Lite | Color grading and editing suite, superseded by the free edition of Resolve |
| `blackmagic-davinci-resolve-project-server` | DaVinci Resolve Project Server | Host for shared project libraries |
| `blackmagic-davinci-resolve-studio` | DaVinci Resolve Studio | Color grading, editing, visual effects and audio post production suite |
| `blackmagic-desktop-video` | Desktop Video | Video capture and playback software for Blackmagic hardware |
| `blackmagic-duplicator` | Blackmagic Duplicator | Utility for updating Blackmagic Duplicator 4K hardware |
| `blackmagic-egpu` | Blackmagic eGPU | Firmware updater files for Blackmagic eGPU and eGPU Pro |
| `blackmagic-ethernet-switch` | Blackmagic Ethernet Switch | Setup and monitoring utility for Blackmagic Ethernet Switch hardware |
| `blackmagic-fairlight-live` | Fairlight Live | Live audio mixing software |
| `blackmagic-fairlight-sound-library` | Blackmagic Fairlight Sound Library | Sound effects for the Fairlight page in DaVinci Resolve |
| `blackmagic-fusion-connect` | Fusion Connect | Avid Media Composer plug-in that sends clips to Fusion |
| `blackmagic-fusion-studio` | Fusion Studio | Visual effects and motion graphics compositing software |
| `blackmagic-hyperdeck` | HyperDeck | Utility for updating Blackmagic HyperDeck recorders |
| `blackmagic-microphone` | Blackmagic Microphone | Setup utility and recorder for the Blackmagic Ambisonic Microphone |
| `blackmagic-multiview` | Blackmagic MultiView | Utility for updating Blackmagic MultiView hardware |
| `blackmagic-raw` | Blackmagic RAW | Player, speed test, SDK and editing plug-ins for Blackmagic RAW video |
| `blackmagic-raw-player` | Blackmagic RAW Player | Player for Blackmagic RAW video files |
| `blackmagic-raw-speed-test` | Blackmagic RAW Speed Test | CPU and GPU benchmark for Blackmagic RAW decoding |
| `blackmagic-smartview` | SmartView | Utility for configuring and updating Blackmagic SmartView displays |
| `blackmagic-streaming` | Blackmagic Streaming | Setup and update utility for streaming encoders, decoders and Web Presenter |
| `blackmagic-teranex` | Teranex | Utility for updating Teranex and Teranex Mini hardware |
| `blackmagic-ultimatte` | Ultimatte | Setup and control software for Blackmagic Ultimatte hardware |
| `blackmagic-ultimatte-12` | Ultimatte 12 | Utility for configuring and updating Ultimatte 12 hardware |
| `blackmagic-ultrascope` | UltraScope | Utility for monitoring and updating Blackmagic UltraScope hardware |
| `blackmagic-video-assist` | Blackmagic Video Assist | Utility for updating Blackmagic Video Assist software |
| `blackmagic-videohub` | Blackmagic Videohub | Control, setup and update utilities for Videohub routers and hardware panels |
| `blackmagic-web-presenter` | Blackmagic Web Presenter | Setup utility for Blackmagic Web Presenter hardware |

These casks need your [registration details](#registration-details). All other casks download
anonymously.

- `blackmagic-davinci-resolve`
- `blackmagic-davinci-resolve-lite`
- `blackmagic-davinci-resolve-project-server`
- `blackmagic-fairlight-live`
- `blackmagic-fairlight-sound-library` (also needs you to [accept its licence agreement](#licence-agreements))
- `blackmagic-fusion-connect`
- `blackmagic-raw` (also needs you to [accept its licence agreement](#licence-agreements))

## Uninstall

```sh
brew uninstall --cask blackmagic-audio-monitor
```

Some casks install a full vendor bundle:

- `blackmagic-camera` and `blackmagic-video-assist` also install the Blackmagic RAW tools and
  plug-ins, the same files as `blackmagic-raw`. They stay until you uninstall the last of these three
  casks. The RAW apps also stay while DaVinci Resolve uses them.
- `blackmagic-cintel` also installs Desktop Video drivers, Media Express and Disk Speed Test.
- `blackmagic-desktop-video` also installs Media Express and Disk Speed Test. It cannot coexist with
  `blackmagic-cintel`, which has its own copy of the same packages. It needs macOS 26 Tahoe or later.
  Allow its three system extensions in System Settings, then restart. To uninstall it, stay at the
  Mac and enter your password when macOS asks, then restart.
- `blackmagic-davinci-resolve` and `blackmagic-davinci-resolve-studio` also install control panel
  support, the Fairlight Audio Accelerator driver and the Blackmagic RAW Player.
- `blackmagic-davinci-resolve-lite` is a 2015 release for Intel Macs and needs Rosetta 2 on Apple
  Silicon. It cannot coexist with the other DaVinci Resolve casks. Uninstalling it keeps any
  PostgreSQL server that its installer added.
- `blackmagic-davinci-resolve-project-server` also installs a PostgreSQL server. Uninstalling the cask
  keeps that server and its databases, because they hold your project libraries. Its installer needs
  Rosetta 2 on Apple Silicon.
- `blackmagic-fairlight-live` also installs Fairlight Live audio panel support, and Apple's ASAF audio
  plug-ins when they are missing or older. Uninstalling it keeps the ASAF plug-ins, which DaVinci
  Resolve Studio also uses, and your projects, mixes and snapshots. Its installer needs Rosetta 2 on
  Apple Silicon.
- `blackmagic-fairlight-sound-library` puts 1.5 GB of sounds in `~/Movies/Fairlight Sound Library`.
  Uninstalling or upgrading moves that folder to the Trash, with any files that you added. Its
  installer needs Rosetta 2 on Apple Silicon.
- `blackmagic-fusion-connect` is an Intel-only plug-in for Avid Media Composer. Its installer deletes
  all other Blackmagic Design plug-ins from Avid's AVX2 plug-in folder.
- `blackmagic-fusion-studio` does not install the Fusion Render Node that is in the same download.
  Uninstalling keeps the licence folder that it shares with DaVinci Resolve, and the template bundle
  that it shares with Render Node.
- `blackmagic-ultrascope` runs the vendor uninstaller to remove its app, drivers and support files,
  and forgets only its `UltraScope`, `UltraScopeAssets` and `UltraScopeUninstaller` receipts. It
  removes the system login hook only when it still points to UltraScope's own script.
- Ultimatte 12 1.0 and the separate Ultimatte 2.4.1 release share three package receipts and
  `/Applications/Blackmagic Ultimatte`; they cannot coexist. Uninstalling either removes the shared
  directory, so reinstall the release you still need. Ultimatte 12's setup app is Intel-only and
  needs Rosetta 2 on Apple Silicon.
- `blackmagic-egpu` installs only firmware files for the eGPU and eGPU Pro, and needs a restart. Its
  installer includes a licence agreement; read and accept it before installing.
- `blackmagic-web-presenter` and `blackmagic-streaming` use the same three package receipts, so they
  cannot coexist. Streaming is the newer product and also sets up Web Presenter.
- `blackmagic-teranex` also installs the Teranex Mini component. It removes the bundled Teranex
  receipts by exact ID rather than deleting receipts by a shared prefix. It requires macOS 11 Big Sur
  or later; the installer supports both Apple silicon and Intel Macs.
- `blackmagic-smartview` removes only its application and application-support directories and its
  three exact package receipts. It does not run the vendor uninstaller, which forgets a broad,
  case-insensitive SmartView receipt prefix.

- `blackmagic-hyperdeck` installs HyperDeck Utility and manuals. If Avid Media Composer is installed
  in its default location, the installer also copies three HyperDeck machine templates there. The
  cask removes those files and only HyperDeck's own receipts and support paths; it does not remove
  another Blackmagic product's files.

Casks that follow a vendor uninstaller remove the same items as that uninstaller. Vendor cleanup can
remove shared components that other Blackmagic products use. If this occurs, install the affected
products again. Items that the vendor uninstaller keeps, for example the Blackmagic RAW Player, stay
installed and keep their package receipts. The cask files contain notes that tell you how to change
this policy.

Homebrew uninstalls a cask with the steps that it saved at install time. If you installed
`blackmagic-camera` or `blackmagic-video-assist` before February 2027, run `brew reinstall --cask` on
it once. Until then, uninstalling it still removes the RAW files that other casks use.

## Registration details

Most Blackmagic downloads are anonymous. You can install them with no configuration. An anonymous
download does not grant a software licence. Some products also need a licence or their hardware: for
example, DaVinci Resolve Studio and Fusion Studio need a licence to activate them, and UltraScope
needs UltraScope hardware.

Some downloads, for example the free edition of DaVinci Resolve and Fairlight Live, are available
only after registration. For these downloads, write your registration details in
`~/.config/bmd-tap/config.json`:

```json
{
  "country": "au",
  "firstname": "…",
  "lastname": "…",
  "email": "…",
  "phone": "…",
  "company": "…",
  "street": "…",
  "city": "…",
  "state": "…"
}
```

- Use your real details. The tap sends your registration to Blackmagic. The tap does not supply
  default values.
- You can set each field with an environment variable, for example `HOMEBREW_BMD_TAP_EMAIL`. An
  environment variable overrides the file. An empty variable has no effect.
- If you set `$XDG_CONFIG_HOME`, the tap reads the file from `$XDG_CONFIG_HOME/bmd-tap/`.
- The default `country` is `au`. Anonymous downloads use only this field.

If a field is missing, the install stops before the download starts. The error message shows the
file path and the necessary JSON. The tap does not prompt you during the install.

## Licence agreements

Some releases are available only after you accept a licence agreement. For these releases, do
these steps:

1. Run `brew install`. The install stops before the download starts and shows the agreement.
2. Read the agreement.
3. If you agree, add this key to `~/.config/bmd-tap/config.json`:

   ```json
   { "agreeToTerms": true }
   ```

4. Run `brew install` again.

The tap reads this key only from the config file. No environment variable sets it. The tap tells
Blackmagic that you accept the licence, so you must accept it deliberately. It applies to every
release that has an agreement, including later ones, so remove it after the install if you do not
want that. At this time, only `blackmagic-fairlight-sound-library` and `blackmagic-raw` use a
download-time licence agreement.

Some installers present their own licence agreements, which you must review and accept yourself.
For example, Ultimatte's cask documents its bundled agreement in a caveat, and Control for
Arduino's anonymous download does not grant a software licence or bypass any applicable licensing
or activation requirements.

## Updates

Each cask has a `livecheck` block that reads the Blackmagic release catalog:

```sh
brew livecheck --cask --newer-only mateusz-plociennik/blackmagic/blackmagic-ethernet-switch
brew outdated --cask
brew upgrade --cask
```

- `brew livecheck` shows a new Blackmagic release immediately.
- `brew outdated` and `brew upgrade` show a new release only after this tap updates the cask.
  A workflow does these updates two times each week.

## Security

The Blackmagic installer URLs are signed and expire after approximately one hour. Thus, a cask
cannot contain a permanent URL. A custom Homebrew download strategy gets a new signed URL at each
install. This has two results:

- **This tap cannot move to homebrew-cask.** Homebrew does not accept custom download strategies
  in official taps ([discussion #574](https://github.com/orgs/Homebrew/discussions/574)).
- **Each install runs Ruby code from this tap, with network access.** Homebrew does not audit
  third-party taps. The code is in [`lib/`](lib). Read it before you trust the tap.

The tap sends an empty `User-Agent` header. The Blackmagic endpoint rejects each `User-Agent` that
contains `curl`, which is the Homebrew default. All other request data is the same as the data
that the Blackmagic web form sends.

Each cask contains a `sha256` checksum. If a download does not agree with the checksum, the
install stops.

## Contributing

Refer to [`CONTRIBUTING.md`](CONTRIBUTING.md).
