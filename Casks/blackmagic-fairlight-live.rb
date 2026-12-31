cask "blackmagic-fairlight-live" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "1.1.1"
  sha256 "5cd1dfe6725b290bc8896af8fb302c3985cb00801f2c2bdd3670aedd50033cb2"

  # Needs registration details; see `blackmagic-davinci-resolve.rb`.
  url "https://sw.blackmagicdesign.com/FairlightLive/v#{version}/Fairlight_Live_#{version}_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Fairlight Live" }
  name "Fairlight Live"
  desc "Live audio mixing software"
  homepage "https://www.blackmagicdesign.com/products/fairlightlive"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Fairlight Live")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  # The pkg's own installer check asks for macOS 14.5, which Homebrew cannot express, so round up.
  depends_on macos: :sequoia

  pkg "Install Fairlight Live #{version}.pkg"

  # What the 1.1.1 pkg writes, and where each piece goes:
  # - `ManifestFairlightLive`: `/Applications/Fairlight Live`, and support files plus an installer
  #   tarball under `/Library/Application Support/Blackmagic Design/Fairlight Live`. Ours.
  # - `ManifestPanelsFairlightLive`: panel device files and a second installer tarball in that same
  #   support folder. Ours. Postinstall scripts then run the nested installers:
  # - `FairlightLive`: Audio Panel Setup, `FairlightLivePanelAPI.framework` and the
  #   `Fairlight Live Audio Panel` support folder. Ours: Resolve's panel receipt is `FairlightPanels`,
  #   with a differently named framework.
  # - `com.Apple.pkg.ASAF.SDK`: Apple's audio units and `/usr/local/lib/libASAF.dylib`, installed only
  #   when missing or older. Resolve Studio installs it too, so its receipt and files stay.
  # No launchd job, kernel extension or system extension is in any of these payloads.
  #
  # The vendor uninstaller deletes only `/Applications/Fairlight Live`, and says to keep application
  # support and preferences. `pkgutil:` also removes the files the pkg put in application support, as
  # the Resolve casks do; anything created there later stays. For receipt-only cleanup, drop `delete:`.
  uninstall pkgutil: [
              "^com\\.blackmagic-design\\.FairlightLive$",
              "^com\\.blackmagic-design\\.ManifestFairlightLive$",
              "^com\\.blackmagic-design\\.ManifestPanelsFairlightLive$",
            ],
            delete:  "/Applications/Fairlight Live"

  # `~/Library/Application Support/Blackmagic Design/Fairlight Live` is left out on purpose: it holds
  # the user's project library, mixes and snapshots.
  zap trash: [
    "~/Library/Preferences/Blackmagic Design/Fairlight Live",
    "~/Library/Preferences/com.blackmagic-design.BlackmagicFairlightLive.plist",
  ]

  # The app is universal, but this pkg and the ASAF pkg inside it do not declare arm64 support, so the
  # macOS installer refuses both without Rosetta 2.
  caveats do
    requires_rosetta
  end
end
