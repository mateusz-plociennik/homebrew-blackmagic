cask "blackmagic-fusion-connect" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "17"
  sha256 "b1d05ea1fdbb4204bcf245c3047e5af74abfd28c40d10c55f57419f274f0cf31"

  # Needs registration details; see `blackmagic-davinci-resolve.rb`.
  #
  # The catalog calls this release "17", but the artifact and its pkg say "17.0". A point release such
  # as "17.1" would not need the `.0`, so check both lines when bumping.
  url "https://sw.blackmagicdesign.com/Fusion/v#{version}.0/Blackmagic_Fusion_Connect_#{version}.0_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Fusion Connect" }
  name "Fusion Connect"
  desc "Avid Media Composer plug-in that sends clips to Fusion"
  homepage "https://www.blackmagicdesign.com/products/fusion"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Fusion Connect")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Fusion Connect v#{version}.0.pkg"

  # `Uninstall Fusion Connect.app` wraps a script that first asks Avid Media Composer to quit and stops
  # if that fails, so its steps are copied here instead of run. The script removes `FusionConnect.avx`,
  # then the shared Avid plug-in folder and the application folder, both only when no other `.avx` is
  # left. Here `rmdir:` gives the plug-in folder the same protection. The application folder always
  # goes: it holds only this product's documents and uninstaller. For receipt-only cleanup, drop
  # `delete:` and `rmdir:`.
  uninstall pkgutil: [
              "^com\\.blackmagic-design\\.FusionConnect$",
              "^com\\.blackmagic-design\\.FusionConnectAssets$",
              "^com\\.blackmagic-design\\.FusionConnectUninstaller$",
            ],
            delete:  [
              "/Applications/Blackmagic Fusion Connect",
              "/Library/Application Support/Avid/AVX2_Plug-ins/Blackmagic Design/FusionConnect.avx",
            ],
            rmdir:   "/Library/Application Support/Avid/AVX2_Plug-ins/Blackmagic Design"

  caveats do
    requires_rosetta
    <<~EOS
      The installer deletes everything in this folder before it adds the plug-in:
        /Library/Application Support/Avid/AVX2_Plug-ins/Blackmagic Design
      Quit Avid Media Composer before you install, upgrade or uninstall.
    EOS
  end
end
