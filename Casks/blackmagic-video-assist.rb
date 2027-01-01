cask "blackmagic-video-assist" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "3.24"
  sha256 "9636e2037664908f070d09043170b13733721102d272e4a1c5de9c90effc2a34"

  url "https://sw.blackmagicdesign.com/VideoAssist/v#{version}/Blackmagic_Video_Assist_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic Video Assist" }
  name "Blackmagic Video Assist"
  desc "Utility for updating Blackmagic Video Assist software"
  homepage "https://www.blackmagicdesign.com/support/family/disk-recorders"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic Video Assist")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Video Assist #{version}.pkg"

  # The RAW files and receipts are shared with `blackmagic-camera`, which explains these steps.
  uninstall_postflight_steps do
    unless_path_exists "/var/db/receipts/com.blackmagic-design.Cameras.plist" do
      unless_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawUninstaller.plist" do
        run "Uninstall Video Assist.app/Contents/Resources/uninstall3.sh", base: :staged_path, sudo: true
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRaw.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRaw"], sudo: true
        end
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawSDK.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRawSDK"], sudo: true
        end
      end
    end
  end

  # `uninstall1.sh` removes the Video Assist app and support files. The vendor's `uninstall.sh` also runs
  # `uninstall3.sh`, for the RAW files; the steps above decide about that one.
  # For receipt-only cleanup, remove this script directive and the RAW script step above.
  uninstall script:  {
              executable: "Uninstall Video Assist.app/Contents/Resources/uninstall1.sh",
              sudo:       true,
            },
            pkgutil: [
              "^com\\.blackmagic-design\\.VideoAssist$",
              "^com\\.blackmagic-design\\.VideoAssistAssets$",
              "^com\\.blackmagic-design\\.VideoAssistUninstaller$",
            ]

  zap trash: [
    "~/Library/Caches/Blackmagic Video Assist Setup",
    "~/Library/Preferences/com.blackmagic-design.Video Assist Setup.plist",
  ]
end
