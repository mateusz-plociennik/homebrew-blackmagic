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

## Uninstall

```sh
brew uninstall --cask blackmagic-audio-monitor
```

Some casks install a full vendor bundle:

- `blackmagic-camera` also installs the Blackmagic RAW tools and plug-ins.
- `blackmagic-cintel` also installs Desktop Video drivers, Media Express and Disk Speed Test.
- `blackmagic-desktop-video` also installs Media Express and Disk Speed Test. It cannot coexist with
  `blackmagic-cintel`, which has its own copy of the same packages. It needs macOS 26 Tahoe or later.
  Allow its three system extensions in System Settings, then restart. To uninstall it, stay at the
  Mac and enter your password when macOS asks, then restart.
- `blackmagic-davinci-resolve` and `blackmagic-davinci-resolve-studio` also install control panel
  support, the Fairlight Audio Accelerator driver and the Blackmagic RAW Player.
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

Where a cask invokes a vendor uninstaller, it removes the same items as that script. Vendor
uninstallers can remove shared components that other Blackmagic products use. If this occurs, install
the affected products again. Items that the vendor uninstaller keeps, for example the Blackmagic RAW
Player, stay installed and keep their package receipts. The cask files contain notes that tell you
how to change this policy.
- `blackmagic-hyperdeck` installs HyperDeck Utility and manuals. If Avid Media Composer is installed
  in its default location, the installer also copies three HyperDeck machine templates there. The
  cask removes those files and only HyperDeck's own receipts and support paths; it does not remove
  another Blackmagic product's files.

Casks that follow a vendor uninstaller remove the same items as that uninstaller. Vendor cleanup can
remove shared components that other Blackmagic products use. If this occurs, install the affected
products again. Items that the vendor uninstaller keeps, for example the Blackmagic RAW Player, stay
installed and keep their package receipts. The cask files contain notes that tell you how to change
this policy.

## Registration details

Most Blackmagic downloads are anonymous. You can install them with no configuration. DaVinci Resolve
Studio is an anonymous download, but you must have a licence to activate it.
Blackmagic's catalog currently lists SmartView 5.0.5 as an anonymous download with no separate
download-terms gate. Its installer includes a separate Blackmagic Design License Agreement; review
its terms and satisfy any applicable licensing, fee, or activation requirements.

The HyperDeck installer is currently an anonymous download with no catalog terms gate. This describes
the download only; it does not waive any separate Blackmagic licence or activation requirements.

Teranex currently has no registration or download-terms gate in the catalog. Anonymous access does not
grant a software or hardware licence or bypass any activation requirement.

Ultimatte 12 1.0 has no catalog registration or download-terms gate. Its installer includes a licence
that you must review and accept if prompted; the release notes describe USB hardware setup and
firmware updates, with no separate software activation step.

UltraScope also downloads anonymously and has no catalog registration or terms gate, but it requires
compatible Blackmagic UltraScope hardware. Anonymous download access does not grant a software licence
or bypass any applicable activation requirement.

Some downloads, for example the free edition of DaVinci Resolve, are available only after
registration. For these downloads, write your registration details in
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
Blackmagic that you accept the licence, so you must accept it deliberately. At this time, no cask
in this tap uses a download-time licence agreement.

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
