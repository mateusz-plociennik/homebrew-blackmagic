# typed: strict
# frozen_string_literal: true

require "tmpdir"
require "cask/cask_loader"
require_relative "support"

camera = Cask::CaskLoader.from_path(File.expand_path("../Casks/blackmagic-camera.rb", __dir__))
uninstall = camera.artifacts.grep(Cask::Artifact::Uninstall).fetch(0)
steps = camera.artifacts.grep(Cask::Artifact::UninstallPostflightSteps).fetch(0).steps

check("Camera invokes the vendor wrapper with its resources as the second argument") do
  script = uninstall.directives.fetch(:script)
  script.fetch(:args) == ["", "#{camera.staged_path}/Uninstall Cameras.app/Contents/Resources"] &&
    script.fetch(:executable) == "Uninstall Cameras.app/Contents/Resources/uninstall.sh" && script.fetch(:sudo)
end

check("Camera receipt cleanup does not delete RAW payload the vendor might preserve") do
  patterns = uninstall.directives.fetch(:pkgutil).map { |pattern| Regexp.new(pattern) }
  raw_receipts = %w[BlackmagicRaw BlackmagicRawSDK BlackmagicRaw_resolve ManifestBlackmagicRawPlayer]
  raw_receipts.none? do |receipt|
    patterns.any? { |pattern| "com.blackmagic-design.#{receipt}".match?(pattern) }
  end
end

check("Camera forgets only the two bundled RAW receipts, guarded by their existence") do
  steps.length == 2 && steps.zip(%w[BlackmagicRaw BlackmagicRawSDK]).all? do |step, receipt|
    step.fetch("type") == "run" && step.fetch("args") == ["--forget", "com.blackmagic-design.#{receipt}"] &&
      step.fetch("sudo") && !step.fetch("allow_failure", false) &&
      step.fetch("guards").fetch(0).fetch("path") == "/var/db/receipts/com.blackmagic-design.#{receipt}.plist"
  end
end

ultimatte = Cask::CaskLoader.from_path(File.expand_path("../Casks/blackmagic-ultimatte.rb", __dir__))
ultimatte_uninstall = ultimatte.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives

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

check("Ultimatte conflicts with Ultimatte 12, which shares its receipts and app directory") do
  ultimatte.conflicts_with.fetch(:cask).include?("blackmagic-ultimatte-12")
end

ultimatte_12 = Cask::CaskLoader.from_path(File.expand_path("../Casks/blackmagic-ultimatte-12.rb", __dir__))
ultimatte_12_uninstall = ultimatte_12.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives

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

check("Ultimatte 12 conflicts with the separate Ultimatte release") do
  ultimatte_12.conflicts_with.fetch(:cask).include?("blackmagic-ultimatte")
end

check("Ultimatte 12 caveats require Rosetta") do
  ultimatte_12.caveats_object.invoked?(:requires_rosetta)
end

check("Web Presenter and Streaming share all their receipts, so each conflicts with the other") do
  casks = %w[blackmagic-web-presenter blackmagic-streaming].map do |token|
    Cask::CaskLoader.from_path(File.expand_path("../Casks/#{token}.rb", __dir__))
  end
  receipts = casks.map { |cask| cask.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives.fetch(:pkgutil) }
  receipts.uniq.length == 1 &&
    casks.each_cons(2).all? { |a, b| a.conflicts_with[:cask].include?(b.token) } &&
    casks.reverse.each_cons(2).all? { |a, b| a.conflicts_with[:cask].include?(b.token) }
end

cintel, desktop_video = %w[blackmagic-cintel blackmagic-desktop-video].map do |token|
  Cask::CaskLoader.from_path(File.expand_path("../Casks/#{token}.rb", __dir__))
end
cintel_uninstall, desktop_video_uninstall = [cintel, desktop_video].map do |cask|
  cask.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives
end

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

check("Cintel bundles every Desktop Video receipt, so each conflicts with the other") do
  (desktop_video_uninstall.fetch(:pkgutil) - cintel_uninstall.fetch(:pkgutil)).empty? &&
    cintel.conflicts_with[:cask].include?(desktop_video.token) &&
    desktop_video.conflicts_with[:cask].include?(cintel.token)
end

hyperdeck = Cask::CaskLoader.from_path(File.expand_path("../Casks/blackmagic-hyperdeck.rb", __dir__))
hyperdeck_uninstall = hyperdeck.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives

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

control_for_arduino = Cask::CaskLoader.from_path(
  File.expand_path("../Casks/blackmagic-control-for-arduino.rb", __dir__),
)
control_for_arduino_uninstall = control_for_arduino.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives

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

casks = Dir[File.expand_path("../Casks/*.rb", __dir__)].map do |path|
  [File.basename(path), Cask::CaskLoader.from_path(path)]
end

check("pkgutil receipt cleanup uses explicit anchored package ids") do
  exact_receipt = /\A\^com\\\.blackmagic-design\\\.[A-Za-z0-9_-]+\$\z/
  bad_patterns = casks.flat_map do |file, cask|
    uninstall_artifact = cask.artifacts.grep(Cask::Artifact::Uninstall).first
    pkgutil = uninstall_artifact&.directives&.fetch(:pkgutil, nil)
    next [] unless pkgutil

    Array(pkgutil).grep_v(exact_receipt).map { |pattern| "#{file}: #{pattern}" }
  end

  bad_patterns.empty? || raise(bad_patterns.join(", "))
end

check("pkgutil receipt cleanup avoids wildcard or grouped regex stanzas") do
  broad_patterns = casks.flat_map do |file, cask|
    uninstall_artifact = cask.artifacts.grep(Cask::Artifact::Uninstall).first
    pkgutil = uninstall_artifact&.directives&.fetch(:pkgutil, nil)
    next [] unless pkgutil

    Array(pkgutil).grep(/[*?|()]/).map { |pattern| "#{file}: #{pattern}" }
  end

  broad_patterns.empty? || raise(broad_patterns.join(", "))
end

ultrascope = casks.find { |file, _| file == "blackmagic-ultrascope.rb" }.last
ultrascope_uninstall = ultrascope.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives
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

teranex = casks.find { |file, _cask| file == "blackmagic-teranex.rb" }&.last

check("Teranex removes the full bundled payload and all four exact receipts") do
  next false unless teranex

  directives = teranex.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives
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
  requirement = teranex&.depends_on&.macos
  requirement && requirement.minimum_version.to_s == "11"
end

smartview = Cask::CaskLoader.from_path(File.expand_path("../Casks/blackmagic-smartview.rb", __dir__))
smartview_uninstall = smartview.artifacts.grep(Cask::Artifact::Uninstall).fetch(0).directives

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
