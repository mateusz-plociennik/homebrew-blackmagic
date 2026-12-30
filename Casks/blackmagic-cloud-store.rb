cask "blackmagic-cloud-store" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "2.1.2"
  sha256 "019d32ebd6b3792c1c9ecf5a588f9445e761fa373e8904333d8d0ffea84eb924"

  url "https://sw.blackmagicdesign.com/CloudStore/v#{version}/Blackmagic_Cloud_Store_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic Cloud Store" }
  name "Blackmagic Cloud Store"
  desc "Utility for setting up Blackmagic Cloud Store network storage"
  homepage "https://www.blackmagicdesign.com/support/family/blackmagic-cloud-store"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic Cloud Store")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Cloud Store #{version}.pkg"

  uninstall pkgutil: [
    "^com\\.blackmagic-design\\.ManifestProxyGenerator$",
    "^com\\.blackmagic-design\\.SharedStorage$",
    "^com\\.blackmagic-design\\.SharedStorageAssets$",
    "^com\\.blackmagic-design\\.SharedStorageUninstaller$",
  ]
end
