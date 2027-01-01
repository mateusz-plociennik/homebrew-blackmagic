cask "blackmagic-camera" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "10.4"
  sha256 "eeb74b7aa7fb1d35e39d8a43551eda123e39e6fe9a07b3fd9ec57082d1a7d46d"

  url "https://sw.blackmagicdesign.com/CinemaCamera/v#{version}/Blackmagic_Camera_Setup_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Blackmagic Camera" }
  name "Blackmagic Camera"
  desc "Camera setup utility and RAW tools for Blackmagic cameras"
  homepage "https://www.blackmagicdesign.com/support/family/professional-cameras"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Blackmagic Camera")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  depends_on :macos

  pkg "Install Cameras #{version}.pkg"

  # Video Assist and Blackmagic RAW install the same RAW files and receipts. Each has a receipt of its
  # own, so the last product to go runs the vendor's RAW script, `uninstall4.sh` here. It removes the
  # RAW SDK, NLE plug-ins and camera datapacks, and keeps the RAW apps while Resolve uses them. So
  # forget the RAW receipts: to pkgutil-uninstall them would delete the apps that the script keeps.
  # The script stops with an error if Avid Media Composer or Premiere Pro does not quit.
  uninstall_postflight_steps do
    unless_path_exists "/var/db/receipts/com.blackmagic-design.VideoAssist.plist" do
      unless_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawUninstaller.plist" do
        run "Uninstall Cameras.app/Contents/Resources/uninstall4.sh", base: :staged_path, sudo: true
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRaw.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRaw"], sudo: true
        end
        if_path_exists "/var/db/receipts/com.blackmagic-design.BlackmagicRawSDK.plist" do
          run "/usr/sbin/pkgutil", args: ["--forget", "com.blackmagic-design.BlackmagicRawSDK"], sudo: true
        end
      end
    end
  end

  # The vendor's `uninstall.sh` runs `uninstall4.sh`, then `uninstall1.sh`, which removes the Camera
  # Setup app and support files. Run only the second here; the steps above decide about the first.
  # For receipt-only cleanup, remove this script directive and the RAW script step above.
  uninstall script:  {
              executable: "Uninstall Cameras.app/Contents/Resources/uninstall1.sh",
              sudo:       true,
            },
            pkgutil: [
              "^com\\.blackmagic-design\\.CameraControllers$",
              "^com\\.blackmagic-design\\.Cameras$",
              "^com\\.blackmagic-design\\.CamerasAssets$",
              "^com\\.blackmagic-design\\.CamerasUninstaller$",
              "^com\\.blackmagic-design\\.MiniRecorder$",
              "^com\\.blackmagic-design\\.SMPTEFiber$",
            ]

  zap trash: [
    "~/Library/Caches/Blackmagic Camera Setup",
    "~/Library/Preferences/com.blackmagic-design.Camera Setup.plist",
  ]
end
