cask "blackmagic-fairlight-sound-library" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "1.0"
  sha256 "5ec9d8ad40106f8e2cda234a8bb36a45a97558879d0b4375bae0ff534b834731"

  # Needs registration details and acceptance of a licence agreement; see README.md.
  url "https://sw.blackmagicdesign.com/BlackmagicFairlightSoundLibrary/v#{version}/Blackmagic_Fairlight_Sound_Library_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic Fairlight Sound Library" }
  name "Blackmagic Fairlight Sound Library"
  desc "Sound effects for the Fairlight page in DaVinci Resolve"
  homepage "https://www.blackmagicdesign.com/products/davinciresolve/fairlight"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic Fairlight Sound Library")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Fairlight Sound Library #{version}.pkg"

  # The pkg only carries an archive. Its postinstall script unpacks that into
  # `~/Movies/Fairlight Sound Library`, records the path in Resolve's preferences, and deletes the archive.
  # There is no vendor uninstaller. The sounds must go on uninstall: if the folder exists, the script
  # cannot unpack a reinstall or a new version over it, and the pkg still reports success. They go to the
  # Trash, because Resolve projects link to them and users can add their own.
  # Resolve's `.soundlibrary` preference stays: it is in the folder of Resolve's own preferences.
  uninstall pkgutil: "^com\\.blackmagic-design\\.ManifestFairlightSoundLibrary$",
            trash:   "~/Movies/Fairlight Sound Library"

  # The pkg does not declare arm64 support, so the macOS installer refuses it without Rosetta 2.
  caveats do
    requires_rosetta
    <<~EOS
      The sounds are in ~/Movies/Fairlight Sound Library. Uninstalling or upgrading moves that folder
      to the Trash, with any files you added. DaVinci Resolve projects link to these sounds.
      The licence lets you use them only in DaVinci Resolve projects.
    EOS
  end
end
