cask "blackmagic-microphone" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "1.0"
  sha256 "c993c2d86ebdea42e87675db333fe4ed98b067d26eeefc17c5e87dae44d0d74a"

  url "https://sw.blackmagicdesign.com/AmbisonicMic/v#{version}/Blackmagic_Microphone_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic Microphone" }
  name "Blackmagic Microphone"
  desc "Setup utility and recorder for the Blackmagic Ambisonic Microphone"
  homepage "https://www.blackmagicdesign.com/products/blackmagicambisonicmicrophone"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic Microphone")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Blackmagic Microphone #{version}.pkg"

  # The vendor script also removes `/Library/Application Support/Blackmagic Design/Blackmagic Microphone`,
  # which no receipt lists. Remove `script:` to revert to receipt-only cleanup.
  uninstall script:  {
              executable: "Uninstall Blackmagic Microphone.app/Contents/Resources/uninstall.sh",
              sudo:       true,
            },
            pkgutil: [
              "^com\\.blackmagic-design\\.Ambisonic$",
              "^com\\.blackmagic-design\\.AmbisonicAssets$",
              "^com\\.blackmagic-design\\.AmbisonicUninstaller$",
            ]

  zap trash: [
    "~/Library/Caches/Blackmagic Microphone Setup",
    "~/Library/Preferences/com.blackmagic-design.AmbisonicRecorder.plist",
    "~/Library/Preferences/com.blackmagic-design.Microphone Setup.plist",
  ]
end
