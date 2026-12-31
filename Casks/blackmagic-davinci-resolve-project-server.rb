cask "blackmagic-davinci-resolve-project-server" do
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_catalog"
  require Tap.fetch("mateusz-plociennik/blackmagic").path/"lib/bmd_download_strategy"

  version "21.1"
  sha256 "5e6f52d6c490fc090157686b82e103e673fc454d32e10d39e557f81f401688fb"

  # Needs registration details; see `blackmagic-davinci-resolve.rb`.
  url "https://sw.blackmagicdesign.com/DaVinciResolve/v#{version}/DaVinci_Resolve_Project_Server_#{version}_Mac.zip",
      using: BmdDownloadStrategy,
      data:  { "product" => "DaVinci Resolve Project Server" }
  name "DaVinci Resolve Project Server"
  desc "Host for shared project libraries"
  homepage "https://www.blackmagicdesign.com/products/davinciresolve"

  livecheck do
    url BmdCatalog::CATALOG_URL
    regex BmdCatalog.release_regex("DaVinci Resolve Project Server")
    strategy :json, &BmdCatalog::MAC_RELEASES
  end

  # The pkg's own installer check asks for macOS 15.0.
  depends_on macos: :sequoia

  pkg "Install DaVinci Resolve Project Server #{version}.pkg"

  # What the 21.1 pkg writes:
  # - `ManifestProjectServer`: `/Applications/DaVinci Resolve Project Server`, plus a PostgreSQL
  #   installer under `/Library/Application Support/Blackmagic Design/DaVinci Resolve Project Server`.
  # - `ManifestPostgres`: only `install_postgres.sh`, in that same folder. It runs the bundled EDB
  #   PostgreSQL 18 installer unless `/Library/PostgreSQL` already has 8.4, 9.5, 13 or 18, edits
  #   `postgresql.conf` and the `postgres` account, and can add `kern.sysv.*` lines to
  #   `/etc/sysctl.conf`.
  #
  # PostgreSQL stays on purpose: the server, its data under `/Library/PostgreSQL`, the `postgres`
  # account and the sysctl lines. The data is the users' project libraries, the server may predate this
  # cask or serve Resolve directly, and the vendor uninstaller deletes only the application folder.
  # Never add those paths to `uninstall` or `zap`. For receipt-only cleanup, drop `delete:`.
  uninstall pkgutil: [
              "^com\\.blackmagic-design\\.ManifestPostgres$",
              "^com\\.blackmagic-design\\.ManifestProjectServer$",
            ],
            delete:  "/Applications/DaVinci Resolve Project Server"

  # Only the folder the pkg's postinstall creates for its log settings.
  zap trash: "~/Library/Preferences/Blackmagic Design/DaVinci Resolve Project Server"

  # The pkg does not declare arm64 support, so the macOS installer refuses it without Rosetta 2.
  caveats do
    requires_rosetta
    <<~EOS
      This also installs a PostgreSQL server, unless /Library/PostgreSQL already has one it can use.

      Uninstalling keeps PostgreSQL and its databases, because they hold your project libraries. Back
      up your project libraries before you remove PostgreSQL yourself.
    EOS
  end
end
