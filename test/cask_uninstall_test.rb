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

casks = Dir[File.expand_path("../Casks/*.rb", __dir__)].map { |path| load_cask(File.basename(path, ".rb")) }

# Every cask. `pkgutil:` deletes the matched receipts' files, so these guard other products' payload.

check("pkgutil receipt cleanup uses explicit anchored package ids") do
  exact_receipt = /\A\^com\\\.blackmagic-design\\\.[A-Za-z0-9_-]+\$\z/
  bad = casks.flat_map do |cask|
    pkgutil_patterns(cask).grep_v(exact_receipt).map { |pattern| "#{cask.token}: #{pattern}" }
  end
  bad.empty? || raise(bad.join(", "))
end

check("no cask deletes the payload of the RAW receipts that Camera, Video Assist and Resolve share") do
  shared = %w[BlackmagicRaw BlackmagicRawSDK BlackmagicRaw_resolve].map { |id| "^com\\.blackmagic-design\\.#{id}$" }
  bad = casks.select { |cask| pkgutil_patterns(cask).intersect?(shared) }
  bad.empty? || raise(bad.map(&:token).join(", "))
end

check("casks that remove the same receipt conflict with each other") do
  bad = casks.permutation(2).reject do |a, b|
    !pkgutil_patterns(a).intersect?(pkgutil_patterns(b)) ||
      Array(a.conflicts_with&.fetch(:cask, nil)).include?(b.token)
  end
  bad.empty? || raise(bad.map { |a, b| "#{a.token} must conflict with #{b.token}" }.join(", "))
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

# Casks that run the vendor script and bundle the shared RAW packages.
{ "blackmagic-camera" => "Uninstall Cameras.app", "blackmagic-video-assist" => "Uninstall Video Assist.app" }
  .each do |token, app|
    cask = load_cask(token)
    steps = cask.artifacts.grep(Cask::Artifact::UninstallPostflightSteps).fetch(0).steps

    check("#{token} invokes the vendor wrapper with its resources as the second argument") do
      uninstall_directives(cask).fetch(:script) == {
        executable: "#{app}/Contents/Resources/uninstall.sh",
        args:       ["", "#{cask.staged_path}/#{app}/Contents/Resources"],
        sudo:       true,
      }
    end

    check("#{token} forgets only the two bundled RAW receipts, guarded by their existence") do
      steps.length == 2 && steps.zip(%w[BlackmagicRaw BlackmagicRawSDK]).all? do |step, receipt|
        step.fetch("type") == "run" && step.fetch("args") == ["--forget", "com.blackmagic-design.#{receipt}"] &&
          step.fetch("sudo") && !step.fetch("allow_failure", false) &&
          step.fetch("guards").fetch(0).fetch("path") == "/var/db/receipts/com.blackmagic-design.#{receipt}.plist"
      end
    end
  end

ultimatte = load_cask("blackmagic-ultimatte")
ultimatte_uninstall = uninstall_directives(ultimatte)

check("Ultimatte removes the SmartRemote plug-in and forgets only its four exact receipts") do
  ultimatte_uninstall.fetch(:script) == {
    executable: "Uninstall Ultimatte.app/Contents/Resources/uninstall.sh",
    sudo:       true,
  } && ultimatte_uninstall.fetch(:pkgutil) == [
    "^com\\.blackmagic-design\\.SmartRemote$",
    "^com\\.blackmagic-design\\.Ultimatte$",
    "^com\\.blackmagic-design\\.UltimatteAssets$",
    "^com\\.blackmagic-design\\.UltimatteUninstaller$",
  ] && ultimatte_uninstall.fetch(:delete) ==
    "/Library/Application Support/Blackmagic Design/Ultimatte/AdminUtility/PlugIns/SmartRemote"
end

ultimatte_12 = load_cask("blackmagic-ultimatte-12")
ultimatte_12_uninstall = uninstall_directives(ultimatte_12)

check("Ultimatte 12 invokes its vendor uninstaller and forgets only its exact shared receipts") do
  ultimatte_12_uninstall.fetch(:script) == {
    executable: "Uninstall Ultimatte.app/Contents/Resources/uninstall.sh",
    sudo:       true,
  } && ultimatte_12_uninstall.fetch(:pkgutil) == [
    "^com\\.blackmagic-design\\.Ultimatte$",
    "^com\\.blackmagic-design\\.UltimatteAssets$",
    "^com\\.blackmagic-design\\.UltimatteUninstaller$",
  ]
end

check("Ultimatte 12 caveats require Rosetta") do
  ultimatte_12.caveats_object.invoked?(:requires_rosetta)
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

check("Desktop Video deactivates its extensions before the vendor script removes their app") do
  resources = "Uninstall Desktop Video.app/Contents/Resources"
  desktop_video_uninstall.fetch(:early_script) ==
    { executable: "#{resources}/uninstall_uid_root.sh", sudo: true } &&
    desktop_video_uninstall.fetch(:script) == { executable: "#{resources}/uninstall.sh", sudo: true }
end

# CI cannot install either cask unattended, so nothing else would notice a missing receipt.
check("Cintel removes every Desktop Video receipt it bundles") do
  (pkgutil_patterns(desktop_video) - pkgutil_patterns(cintel)).empty?
end

hyperdeck = load_cask("blackmagic-hyperdeck")
hyperdeck_uninstall = uninstall_directives(hyperdeck)

check("HyperDeck forgets only its three exact package receipts") do
  hyperdeck_uninstall.fetch(:pkgutil) == [
    "^com\\.blackmagic-design\\.HyperDeck$",
    "^com\\.blackmagic-design\\.HyperDeckAssets$",
    "^com\\.blackmagic-design\\.HyperDeckUninstaller$",
  ]
end

check("HyperDeck removes only its app, support files, and copied Avid templates") do
  hyperdeck_uninstall.fetch(:delete) == [
    "/Applications/Avid Media Composer/SupportingFiles/Machine_Templates/" \
    "Blackmagic Design HyperDeck 24P.txt",
    "/Applications/Avid Media Composer/SupportingFiles/Machine_Templates/" \
    "Blackmagic Design HyperDeck NTSC.txt",
    "/Applications/Avid Media Composer/SupportingFiles/Machine_Templates/" \
    "Blackmagic Design HyperDeck PAL.txt",
    "/Applications/Blackmagic HyperDeck",
    "/Library/Application Support/Blackmagic Design/HyperDeck",
  ]
end

control_for_arduino = load_cask("blackmagic-control-for-arduino")
control_for_arduino_uninstall = uninstall_directives(control_for_arduino)

check("Control for Arduino runs its uninstaller and removes only its exact package receipts") do
  script = control_for_arduino_uninstall.fetch(:script)
  script.fetch(:executable) ==
    "Uninstall Blackmagic Shield for Arduino.app/Contents/Resources/uninstall.sh" &&
    script.fetch(:sudo) &&
    control_for_arduino_uninstall.fetch(:pkgutil) == [
      "^com\\.blackmagic-design\\.CameraControl$",
      "^com\\.blackmagic-design\\.CameraControlAssets$",
      "^com\\.blackmagic-design\\.CameraControlUninstaller$",
    ]
end

ultrascope = load_cask("blackmagic-ultrascope")
ultrascope_uninstall = uninstall_directives(ultrascope)
ultrascope_postflight = ultrascope.artifacts.grep(Cask::Artifact::UninstallPostflightSteps).fetch(0).steps

check("UltraScope runs its installed uninstaller and forgets only its exact receipts") do
  ultrascope_uninstall.fetch(:script).fetch(:executable) ==
    "/Applications/Blackmagic UltraScope/Uninstall UltraScope.app/Contents/Resources/uninstall.sh" &&
    ultrascope_uninstall.fetch(:script).fetch(:sudo) &&
    ultrascope_uninstall.fetch(:pkgutil) == [
      "^com\\.blackmagic-design\\.UltraScope$",
      "^com\\.blackmagic-design\\.UltraScopeAssets$",
      "^com\\.blackmagic-design\\.UltraScopeUninstaller$",
    ]
end

check("UltraScope removes only its own system login hook") do
  args = ultrascope_postflight.fetch(0).fetch("args")
  command = args.fetch(1)
  command.include?("defaults read com.apple.loginwindow LoginHook") &&
    command.include?("/usr/bin/sed") &&
    command.include?(
      "if [ \"$hook\" = '/Library/Application Support/Blackmagic Design/" \
      "Blackmagic UltraScope/UltraScopeLoginItem.sh' ]",
    )
end

check("UltraScope login-hook cleanup matches quoted, escaped defaults output only") do
  args = ultrascope_postflight.fetch(0).fetch("args")
  Dir.mktmpdir("ultrascope-hook-test") do |dir|
    defaults = File.join(dir, "defaults")
    log = File.join(dir, "calls")
    File.write(defaults, <<~SH)
      #!/bin/sh
      if [ "$1" = read ]; then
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
    matches_ultrascope && deleted_ultrascope && matches_other && left_other_hook
  end
end

check("UltraScope documents vendor cleanup and the receipt-only alternative") do
  source = File.read(File.expand_path("../Casks/blackmagic-ultrascope.rb", __dir__))
  source.include?("removes UltraScope's app, drivers, support files and startup item") &&
    source.include?("no shared app or receipt paths") &&
    source.include?("For receipt-only cleanup, remove this script directive")
end

teranex = load_cask("blackmagic-teranex")

check("Teranex removes the full bundled payload and all four exact receipts") do
  directives = uninstall_directives(teranex)
  delete_targets = directives.fetch(:delete)
  mini_payload_paths = [
    "/Library/Application Support/Blackmagic Design/Teranex/AdminUtility/PlugIns/TeranexMini/libTeranexMiniSetup.dylib",
    "/Library/Application Support/Blackmagic Design/Teranex/AdminUtility/PlugIns/IPVideo/libIPVideoSetup.dylib",
    "/Library/Application Support/Blackmagic Design/Teranex/AdminUtility/PlugIns/TeranexMini8k/libTeranexMini8kSetup.dylib",
  ]
  directives.fetch(:quit) == "com.blackmagic-design.teranex.utility" &&
    delete_targets == [
      "/Applications/Blackmagic Teranex",
      "/Library/Application Support/Blackmagic Design/Teranex",
    ] &&
    mini_payload_paths.all? do |payload|
      delete_targets.any? { |target| payload == target || payload.start_with?("#{target}/") }
    end &&
    directives.fetch(:pkgutil) == [
      "^com\\.blackmagic-design\\.Teranex$",
      "^com\\.blackmagic-design\\.TeranexAssets$",
      "^com\\.blackmagic-design\\.TeranexMini$",
      "^com\\.blackmagic-design\\.TeranexUninstaller$",
    ]
end

check("Teranex requires the minimum macOS version stated in its release notes") do
  requirement = teranex.depends_on.macos
  requirement && requirement.minimum_version.to_s == "11"
end

smartview = load_cask("blackmagic-smartview")
smartview_uninstall = uninstall_directives(smartview)

check("SmartView removes only its exact receipts and product-owned directories") do
  smartview_uninstall.fetch(:pkgutil) == [
    "^com\\.blackmagic-design\\.SmartView$",
    "^com\\.blackmagic-design\\.SmartViewAssets$",
    "^com\\.blackmagic-design\\.SmartViewUninstaller$",
  ] && smartview_uninstall.fetch(:delete) == [
    "/Applications/Blackmagic SmartView",
    "/Library/Application Support/Blackmagic Design/Blackmagic SmartView",
  ] && !smartview_uninstall.key?(:script)
end

report_failures!
