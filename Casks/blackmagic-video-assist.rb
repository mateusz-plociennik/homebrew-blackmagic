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

  # Forget, rather than pkgutil-uninstall, the RAW receipts: the vendor script decides which shared
  # apps Resolve still needs, and deleting their receipt payload would undo that. Same policy as
  # `blackmagic-camera`, which bundles the same two packages.
  uninstall_postflight_steps do
    if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRaw.plist" do
      run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRaw"], sudo: true
    end
    if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawSDK.plist" do
      run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRawSDK"], sudo: true
    end
  end

  # Vendor uninstall1.sh removes the Video Assist app and support files; uninstall3.sh removes the
  # RAW SDK, NLE plug-ins and camera datapacks, keeping the RAW apps only when Resolve uses them.
  # It does not check for `blackmagic-camera`, so with both installed it also deletes that cask's RAW
  # files; the Camera script does the same in reverse.
  # For receipt-only cleanup, remove this script directive; the shared RAW files then remain.
  uninstall script:  {
              executable: "Uninstall Video Assist.app/Contents/Resources/uninstall.sh",
              args:       ["", "#{staged_path}/Uninstall Video Assist.app/Contents/Resources"],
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
