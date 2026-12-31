cask "blackmagic-fusion-studio" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "21.2.2"
  sha256 "6f93db3b54c1a72ab63672e350274df430a5dbadc6900dc04414ac44616e8256"

  url "https://sw.blackmagicdesign.com/Fusion/v#{version}/Blackmagic_Fusion_Studio_#{version}_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Fusion Studio" }
  name "Fusion Studio"
  desc "Visual effects and motion graphics compositing software"
  homepage "https://www.blackmagicdesign.com/products/fusion"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Fusion Studio")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  # The installer checks for macOS 14.0, but its ReadMe asks for "macOS 15 Sequoia or later".
  depends_on macos: :sequoia

  # The DMG also has a Render Node installer with its own receipts, folder, uninstaller and launch
  # daemon (`com.blackmagicdesign.fusion.server`). This cask neither installs nor removes it.
  pkg "Install Fusion Studio v#{version}.pkg"

  # Forget this receipt, do not uninstall it: its only file outside the app folder is
  # `/Library/Application Support/Blackmagic Design/Fusion/Templates.drfx`. Render Node installs the
  # same file, and the vendor uninstaller keeps it.
  uninstall_postflight_steps do
    if_path_exists "/var/db/receipts/com.blackmagic-design.Fusion#{version.major}StudioAssets.plist" do
      run "/usr/sbin/pkgutil",
          args: ["--forget", "com.blackmagic-design.Fusion#{version.major}StudioAssets"],
          sudo: true
    end
  end

  # The vendor script (21.2.2) quits Fusion, then removes its app, both `BlackmagicFusion.py` modules in
  # `/Library/Python`, and `/Applications/Blackmagic Fusion 21` if no other app is in it.
  # Do not delete these two folders, which the installer's postinstall makes but no receipt lists:
  # - `/Library/Application Support/Blackmagic Design/DaVinci Resolve`: "License dir used by
  #   Resolve/Fusion" (postinstall), and Resolve's own files.
  # - `/Library/Application Support/Reprise`: "Tmp dir used by RLM", the licence manager.
  # For receipt-only cleanup, remove `script:` and the steps above, and add the `StudioAssets` receipt
  # to `pkgutil:`. That also deletes the shared `Templates.drfx`.
  uninstall script:  {
              executable: "Uninstall Fusion.app/Contents/Resources/uninstall.sh",
              sudo:       true,
            },
            pkgutil: [
              "^com\\.blackmagic-design\\.Fusion#{version.major}Studio$",
              "^com\\.blackmagic-design\\.Fusion#{version.major}StudioUninstaller$",
            ]

  caveats do
    <<~EOS
      Fusion Studio is paid software. Blackmagic activates it with a DaVinci Resolve licence.
    EOS
  end
end
