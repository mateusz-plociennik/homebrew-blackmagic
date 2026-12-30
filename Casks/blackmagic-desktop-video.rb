cask "blackmagic-desktop-video" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "16.6"
  sha256 "929020edc8e10e0f48e4a91511aafa13a606c56f4035e8ff82bc03bcf6855ccc"

  url "https://sw.blackmagicdesign.com/DesktopVideo/v#{version}/Blackmagic_Desktop_Video_Macintosh_#{version}.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "Desktop Video" }
  name "Desktop Video"
  desc "Video capture and playback software for Blackmagic hardware"
  homepage "https://www.blackmagicdesign.com/support/family/capture-and-playback"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("Desktop Video")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  # Cintel bundles its own Desktop Video, under the same five receipts and paths.
  conflicts_with cask: "blackmagic-cintel"
  depends_on macos: :tahoe

  pkg "Install Desktop Video #{version}.pkg"

  # Same vendor scripts, in the same order, as the Desktop Video half of blackmagic-cintel.
  # uninstall_uid_root.sh unloads the launch daemons and deactivates the system extensions; uninstall.sh
  # removes everything else. macOS asks for a password per extension, and the scripts wait for it.
  # They leave DesktopVideoHelper, the plist and helper that driver deactivation creates, and the
  # driver app's two login agents (PostInstall's label and file name differ), so remove those here.
  # For receipt-only cleanup, remove both script directives. That strands the system extensions, so
  # deactivate them first with uninstall_uid_root.sh.
  uninstall early_script: {
              executable: "Uninstall Desktop Video.app/Contents/Resources/uninstall_uid_root.sh",
              sudo:       true,
            },
            launchctl:    [
              "com.blackmagic-design.desktopvideo.helper",
              "com.blackmagic-design.DesktopVideoDriverExtension.Helper",
              "com.blackmagic-design.DesktopVideoDriverExtensionPostInstall",
              "com.blackmagic-design.DesktopVideoDriverExtensionRemove",
            ],
            script:       {
              executable: "Uninstall Desktop Video.app/Contents/Resources/uninstall.sh",
              sudo:       true,
            },
            pkgutil:      [
              "^com\\.blackmagic-design\\.DesktopVideo$",
              "^com\\.blackmagic-design\\.DesktopVideoAssets$",
              "^com\\.blackmagic-design\\.DesktopVideoUninstaller$",
              "^com\\.blackmagic-design\\.DiskSpeedTest$",
              "^com\\.blackmagic-design\\.MediaExpress$",
            ],
            delete:       [
              "/Library/LaunchAgents/com.blackmagic-design.DesktopVideoDriverExtensionRemove.plist",
              "/Library/LaunchAgents/com.blackmagic-design.DesktopVideoDriverPostInstall.plist",
              "/Library/LaunchDaemons/com.blackmagic-design.DesktopVideoDriverExtension.Helper.plist",
              "/Library/LaunchDaemons/com.blackmagic-design.DesktopVideoHelper.plist",
              "/Library/PrivilegedHelperTools/com.blackmagic-design.DesktopVideoDriverExtension.Helper",
            ],
            rmdir:        "/Library/Application Support/Blackmagic Design"

  caveats do
    <<~EOS
      Desktop Video needs three system extensions. macOS asks for each one in turn, after you allow
      the one before it. Allow them in System Settings > General > Login Items & Extensions, then
      restart.

      To uninstall, stay at the Mac: macOS asks for your password for each extension, and Homebrew
      waits until you answer. Restart afterwards to finish removing the camera extension.
    EOS
  end
end
