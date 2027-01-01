cask "blackmagic-davinci-resolve-lite" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "11.3.1"
  sha256 "8dba063ee69d1f81ddd5534938e1d2f59a5c869bea71b5ed150cb6c5df522fc2"

  # Needs registration details; see `blackmagic-davinci-resolve.rb`.
  url "https://sw.blackmagicdesign.com/DaVinciResolveLite/v#{version}/DaVinci_Resolve_Lite_#{version}_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "DaVinci Resolve Lite" }
  name "DaVinci Resolve Lite"
  desc "Color grading and editing suite, superseded by the free edition of Resolve"
  homepage "https://www.blackmagicdesign.com/support/family/davinci-resolve-and-fusion"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("DaVinci Resolve Lite")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  # Same application and support folders as the current editions, and the same `Manifest` receipt as
  # Studio.
  conflicts_with cask: [
    "blackmagic-davinci-resolve",
    "blackmagic-davinci-resolve-studio",
  ]
  depends_on :macos

  pkg "Install Resolve #{version} Lite.pkg"

  # `Manifest` is the pkg's only Blackmagic receipt: Resolve, its panel daemons (which the postinstall
  # makes setuid root), and the nested installers under `Prereqs`.
  #
  # The vendor script unloads the panel daemon, deletes `/Applications/DaVinci Resolve` and the older
  # `/Applications/DaVinci Resolve.app`, and keeps application support and preferences. `pkgutil:` also
  # removes the files the pkg put there, setuid daemons included, as the other Resolve casks do.
  # Databases, projects and settings created later stay. For receipt-only cleanup, drop `delete:`.
  #
  # The postinstall's `Prereqs` scripts are written to install PostgreSQL 8.4 with a `resolve` database
  # and a `postgres` account, add `kern.sysv.*` lines to `/etc/sysctl.conf`, and install NVIDIA's CUDA
  # driver when they find an NVIDIA card. The vendor script removes none of that, so neither does this
  # cask: the database holds projects, and Resolve Project Server uses the same account.
  uninstall launchctl: "com.blackmagic-design.DaVinciResolveBMDPanelDaemon",
            pkgutil:   "^com\\.blackmagic-design\\.Manifest$",
            delete:    [
              "/Applications/DaVinci Resolve",
              "/Applications/DaVinci Resolve.app",
              "/var/tmp/davinci_socket",
            ]

  caveats do
    requires_rosetta
    <<~EOS
      This is a 2015 release. macOS 10.15 Catalina and later cannot run its 32-bit QuickTime decoder.
      On macOS 26 its PostgreSQL installer also fails, so it keeps projects in its own disk database.
      For the current free edition, install blackmagic-davinci-resolve instead.

      Uninstalling keeps your projects, and any PostgreSQL server that the installer added.
    EOS
  end
end
