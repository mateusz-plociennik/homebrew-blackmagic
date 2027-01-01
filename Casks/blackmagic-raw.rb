cask "blackmagic-raw" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "6.1"
  sha256 "b4bc3dfe040a913e0fa461e51fc9b49da8a70b451c71c608386a5ffd33d91b91"

  # Needs registration details and acceptance of a licence agreement; see README.md.
  url "https://sw.blackmagicdesign.com/BlackmagicRAW/v#{version}/Blackmagic_RAW_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic RAW" }
  name "Blackmagic RAW"
  desc "Player, speed test, SDK and editing plug-ins for Blackmagic RAW video"
  homepage "https://www.blackmagicdesign.com/products/blackmagicraw"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic RAW")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Blackmagic RAW #{version}.pkg"

  # The RAW files and receipts are shared with `blackmagic-camera`, which explains these steps.
  # This product's own receipt covers only `Uninstall Blackmagic RAW.app`.
  uninstall_postflight_steps do
    unless_path_exists "/var/db/receipts/com.blackmagic-design.Cameras.plist" do
      unless_path_exists "/var/db/receipts/com.blackmagic-design.VideoAssist.plist" do
        run "Uninstall Blackmagic RAW.app/Contents/Resources/uninstall.sh", base: :staged_path, sudo: true
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRaw.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRaw"], sudo: true
        end
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawSDK.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRawSDK"], sudo: true
        end
      end
    end
  end

  uninstall pkgutil: "^com\\.blackmagic-design\\.BlackmagicRawUninstaller$"
end
