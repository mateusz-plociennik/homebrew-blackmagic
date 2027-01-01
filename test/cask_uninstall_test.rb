# typed: strict
# frozen_string_literal: true

require "tmpdir"
require "cask/cask_loader"
require_relative "support"

def load_cask(token)
  Cask::CaskLoader.from_path(File.expand_path("../Casks/#{token}.rb", __dir__))
end

def uninstall_directives(cask)
  cask.artifacts.grep(Cask::Artifact::Uninstall).first&.directives || {}
end

def pkgutil_patterns(cask)
  Array(uninstall_directives(cask)[:pkgutil])
end

def deleted_paths(cask)
  uninstall_directives(cask).values_at(:delete, :trash).flatten.compact.map { |path| path.to_s.chomp("/") }
end

def removals(cask)
  uninstall_directives(cask).values_at(:pkgutil, :launchctl, :quit).flatten.compact + deleted_paths(cask)
end

# Whether removing one of these also removes the other: the same item, or a folder and its content.
def overlap?(item, other)
  "#{item}/".start_with?("#{other}/") || "#{other}/".start_with?("#{item}/")
end

casks = Dir[File.expand_path("../Casks/*.rb", __dir__)].map { |path| load_cask(File.basename(path, ".rb")) }

# Every cask. `pkgutil:` deletes the matched receipts' files, so these guard other products' payload.

check("pkgutil receipt cleanup uses explicit anchored package ids") do
  exact_receipt = /\A\^com\\\.blackmagic-design\\\.[A-Za-z0-9_-]+\$\z/
  bad = casks.flat_map do |cask|
    pkgutil_patterns(cask).grep_v(exact_receipt).map { |pattern| "#{cask.token}: #{pattern}" }
  end
  bad.empty? || raise(bad.join(", "))
end

check("no cask deletes the payload of the RAW and Fairlight driver receipts that several products share") do
  shared = %w[BlackmagicRaw BlackmagicRawSDK BlackmagicRaw_resolve FairlightDriver].map do |id|
    "^com\\.blackmagic-design\\.#{id}$"
  end
  bad = casks.select { |cask| pkgutil_patterns(cask).intersect?(shared) }
  bad.empty? || raise(bad.map(&:token).join(", "))
end

check("no cask uninstalls or zaps PostgreSQL, whose databases hold Resolve project libraries") do
  bad = casks.select do |cask|
    cask.artifacts.grep(Cask::Artifact::AbstractUninstall).any? { |a| a.directives.to_s.include?("/PostgreSQL") }
  end
  bad.empty? || raise(bad.map(&:token).join(", "))
end

# Fusion's `Assets` receipts list the `Templates.drfx` that Studio and Render Node both install.
check("no cask deletes the payload of a Fusion Assets receipt") do
  bad = casks.select { |cask| pkgutil_patterns(cask).any?(/Fusion\d+\w*Assets/) }
  bad.empty? || raise(bad.map(&:token).join(", "))
end

check("casks that remove the same receipt, job or path conflict with each other") do
  bad = casks.permutation(2).select do |a, b|
    removals(a).any? { |item| removals(b).any? { |other| overlap?(item, other) } } &&
      Array(a.conflicts_with&.fetch(:cask, nil)).exclude?(b.token)
  end
  bad.empty? || raise(bad.map { |a, b| "#{a.token} must conflict with #{b.token}" }.join(", "))
end

# Products without a cask here, such as Fusion Render Node, have no conflict for the check above to find.
check("casks that bundle only their own product remove nothing that is named after another one") do
  own = { "control-for-arduino" => /CameraControl/, "hyperdeck" => /hyperdeck/i, "smartview" => /smartview/i,
          "teranex" => /teranex/i, "ultimatte" => /ultimatte|smartremote/i, "ultimatte-12" => /ultimatte/i,
          "ultrascope" => /ultrascope/i }
  bad = own.flat_map { |name, pattern| removals(load_cask("blackmagic-#{name}")).grep_v(pattern) }
  bad.empty? || raise(bad.join(", "))
end

# Homebrew runs `rm -rf` as root on these paths, after it expands globs.
check("casks delete only exact paths, never the home folder or a folder that other products use") do
  raw_apps = "/Applications/Blackmagic RAW"
  shared = [
    "/Applications/Avid Media Composer/SupportingFiles/Machine_Templates",
    raw_apps,
    "/Library/Application Support/Blackmagic Design",
    # Resolve and Fusion keep their shared licence in these two.
    "/Library/Application Support/Blackmagic Design/DaVinci Resolve",
    "/Library/Application Support/Reprise",
    "/Library/Extensions/CrystalDriver.kext",
    "/Library/OFX/Plugins",
  ]
  # To the Trash only: its installer cannot unpack a new version over this folder.
  trashed = { "blackmagic-fairlight-sound-library" => ["~/Movies/Fairlight Sound Library"] }
  bad = casks.flat_map do |cask|
    deleted = Array(uninstall_directives(cask)[:delete]).map { |path| path.to_s.chomp("/") }
    allowed = trashed.fetch(cask.token, []) - deleted
    unsafe = (deleted_paths(cask) - allowed).select do |path|
      path.match?(/[*?\[{]/) || path.start_with?("~") || path != File.expand_path(path) ||
        "#{path}/".start_with?("/Users/", "#{raw_apps}/") ||
        shared.any? { |folder| "#{folder}/".start_with?("#{path}/") }
    end
    unsafe.map { |path| "#{cask.token}: #{path}" }
  end
  bad.empty? || raise(bad.join(", "))
end

# A relative path is inside the cask's own download.
check("vendor scripts are the product's own, run as root in the right order, and get their resources") do
  bad = casks.reject do |cask|
    # These two run the vendor's RAW script separately; see the RAW checks below.
    main = %w[blackmagic-camera blackmagic-video-assist].include?(cask.token) ? "uninstall1.sh" : "uninstall.sh"
    names = { early_script: "uninstall_uid_root.sh", script: main }
    names.all? do |directive, name|
      script = uninstall_directives(cask)[directive]
      next true unless script

      folder, file = File.split(script.fetch(:executable))
      own = !folder.start_with?("/") || folder.start_with?("/Applications/Blackmagic #{cask.name.first}/")
      own && folder.split("/").exclude?("..") && file == name && script[:sudo] &&
        [nil, ["", "#{cask.staged_path}/#{folder}"]].include?(script[:args])
    end
  end
  bad.empty? || raise(bad.map(&:token).join(", "))
end

check("casks whose vendor script forgets receipts by prefix do not run it") do
  %w[blackmagic-hyperdeck blackmagic-smartview blackmagic-teranex].none? do |token|
    uninstall_directives(load_cask(token)).key?(:script)
  end
end

# CI compares receipts only, so it does not see these files.
check("HyperDeck and Ultimatte delete the files that their receipts and vendor scripts leave") do
  avid_templates = %w[24P NTSC PAL].map do |format|
    "/Applications/Avid Media Composer/SupportingFiles/Machine_Templates/Blackmagic Design HyperDeck #{format}.txt"
  end
  smart_remote = "/Library/Application Support/Blackmagic Design/Ultimatte/AdminUtility/PlugIns/SmartRemote"
  (avid_templates - deleted_paths(load_cask("blackmagic-hyperdeck"))).empty? &&
    deleted_paths(load_cask("blackmagic-ultimatte")).include?(smart_remote)
end

check("zap paths are exact and belong to one product") do
  zap_paths = lambda do |cask|
    cask.artifacts.grep(Cask::Artifact::Zap).flat_map { |zap| Array(zap.directives[:trash]) }
  end
  wildcards = casks.select { |cask| zap_paths.call(cask).any?(/[*?\[{]/) }.map(&:token)
  shared = casks.combination(2).select do |a, b|
    zap_paths.call(a).any? { |path| zap_paths.call(b).any? { |other| overlap?(path, other) } } &&
      Array(a.conflicts_with&.fetch(:cask, nil)).exclude?(b.token)
  end
  bad = wildcards + shared.map { |a, b| "#{a.token} and #{b.token}" }
  bad.empty? || raise(bad.join(", "))
end

# The casks themselves load `BmdCatalog`, from the tap.
check("the product a cask downloads is the one its livecheck watches") do
  bad = casks.reject do |cask|
    cask.livecheck.regex == BmdCatalog.release_regex(cask.url.data.fetch("product"))
  end
  bad.empty? || raise(bad.map(&:token).join(", "))
end

check("the README lists every cask") do
  readme = File.read(File.expand_path("../README.md", __dir__))
  missing = casks.map(&:token).reject { |token| readme.include?("| `#{token}` |") }
  missing.empty? || raise(missing.join(", "))
end

# Products that install the same RAW files and receipts: a receipt of its own, and its vendor RAW script.
raw_products = {
  "blackmagic-camera"       => ["Cameras", "Uninstall Cameras.app/Contents/Resources/uninstall4.sh"],
  "blackmagic-video-assist" => ["VideoAssist", "Uninstall Video Assist.app/Contents/Resources/uninstall3.sh"],
  "blackmagic-raw"          => [
    "BlackmagicRawUninstaller", "Uninstall Blackmagic RAW.app/Contents/Resources/uninstall.sh"
  ],
}
raw_owners = raw_products.values.map(&:first)
raw_receipts = %w[BlackmagicRaw BlackmagicRawSDK]
raw_products.each do |token, (own_receipt, raw_script)|
  check("#{token} removes the shared RAW files and receipts only when no other RAW product is installed") do
    cask = load_cask(token)
    plist = ->(receipt) { "/var/db/receipts/com.blackmagic-design.#{receipt}.plist" }
    last_one = (raw_owners - [own_receipt]).map { |receipt| ["unless_exists", plist.call(receipt)] }
    expected = [[raw_script, [], last_one]] + raw_receipts.map do |receipt|
      forget = ["--forget", "com.blackmagic-design.#{receipt}"]
      ["/usr/sbin/pkgutil", forget, [*last_one, ["if_exists", plist.call(receipt)]]]
    end

    steps = cask.artifacts.grep(Cask::Artifact::UninstallPostflightSteps).fetch(0).steps
    actual = steps.map do |step|
      guards = step.fetch("guards").map { |guard| guard.values_at("condition", "path") }
      [step.fetch("command").fetch("path"), step.fetch("args", []), guards]
    end
    actual == expected && steps.all? { |step| step["sudo"] && !step["allow_failure"] } &&
      pkgutil_patterns(cask).include?("^com\\.blackmagic-design\\.#{own_receipt}$")
  end
end

cintel, desktop_video = %w[blackmagic-cintel blackmagic-desktop-video].map { |token| load_cask(token) }
cintel_uninstall, desktop_video_uninstall = [cintel, desktop_video].map { |cask| uninstall_directives(cask) }

check("Cintel and Desktop Video remove the jobs and files that the vendor scripts leave") do
  [cintel_uninstall, desktop_video_uninstall].all? do |directives|
    directives.fetch(:launchctl) == [
      "com.blackmagic-design.desktopvideo.helper",
      "com.blackmagic-design.DesktopVideoDriverExtension.Helper",
      "com.blackmagic-design.DesktopVideoDriverExtensionPostInstall",
      "com.blackmagic-design.DesktopVideoDriverExtensionRemove",
    ] && directives.fetch(:delete) == [
      "/Library/LaunchAgents/com.blackmagic-design.DesktopVideoDriverExtensionRemove.plist",
      "/Library/LaunchAgents/com.blackmagic-design.DesktopVideoDriverPostInstall.plist",
      "/Library/LaunchDaemons/com.blackmagic-design.DesktopVideoDriverExtension.Helper.plist",
      "/Library/LaunchDaemons/com.blackmagic-design.DesktopVideoHelper.plist",
      "/Library/PrivilegedHelperTools/com.blackmagic-design.DesktopVideoDriverExtension.Helper",
    ]
  end
end

check("casks with a vendor root script run it before the main script removes the app it needs") do
  [cintel_uninstall, desktop_video_uninstall, uninstall_directives(load_cask("blackmagic-videohub"))]
    .all? { |directives| directives.key?(:early_script) && directives.key?(:script) }
end

check("Cintel gives both vendor wrappers the resources argument that they need") do
  cintel_uninstall.values_at(:early_script, :script).all? { |script| script.key?(:args) }
end

# CI cannot install either cask unattended, so nothing else would notice a missing receipt.
check("Cintel removes every Desktop Video receipt it bundles") do
  (pkgutil_patterns(desktop_video) - pkgutil_patterns(cintel)).empty?
end

# Nor can it install the free edition of Resolve. Studio, which it can install, has the same policy.
check("Resolve removes every receipt that Studio removes, except those of Studio's own packages") do
  studio, free = %w[blackmagic-davinci-resolve-studio blackmagic-davinci-resolve].map do |token|
    pkgutil_patterns(load_cask(token))
  end
  studio - free == ["^com\\.blackmagic-design\\.Manifest$", "^com\\.blackmagic-design\\.ManifestPlugin$"]
end

ultrascope = load_cask("blackmagic-ultrascope")
ultrascope_postflight = ultrascope.artifacts.grep(Cask::Artifact::UninstallPostflightSteps).fetch(0).steps

check("UltraScope login-hook cleanup matches quoted, escaped defaults output only") do
  step = ultrascope_postflight.fetch(0)
  args = step.fetch("args")
  Dir.mktmpdir("ultrascope-hook-test") do |dir|
    defaults = File.join(dir, "defaults")
    log = File.join(dir, "calls")
    File.write(defaults, <<~SH)
      #!/bin/sh
      if [ "$*" = "read com.apple.loginwindow LoginHook" ]; then
        printf '%s\\n' "$MOCK_LOGIN_HOOK"
      else
        printf '%s\\n' "$*" >> "$MOCK_DEFAULTS_LOG"
      fi
    SH
    File.chmod(0755, defaults)
    command = args.fetch(1).gsub("/usr/bin/defaults", defaults)
    ultra_scope_hook =
      "\"/Library/Application\\\\ Support/Blackmagic\\\\ Design/Blackmagic\\\\ UltraScope/UltraScopeLoginItem.sh\""
    unrelated_hook = "\"/Library/Application\\\\ Support/Other/OtherLoginItem.sh\""

    matches_ultrascope = system(
      { "MOCK_LOGIN_HOOK" => ultra_scope_hook, "MOCK_DEFAULTS_LOG" => log },
      "/bin/sh", "-c", command, out: File::NULL, err: File::NULL
    )
    deleted_ultrascope = File.read(log).include?("delete com.apple.loginwindow LoginHook")
    File.delete(log)

    matches_other = system(
      { "MOCK_LOGIN_HOOK" => unrelated_hook, "MOCK_DEFAULTS_LOG" => log },
      "/bin/sh", "-c", command, out: File::NULL, err: File::NULL
    )
    left_other_hook = !File.exist?(log)
    step.fetch("sudo") && matches_ultrascope && deleted_ultrascope && matches_other && left_other_hook
  end
end

report_failures!
