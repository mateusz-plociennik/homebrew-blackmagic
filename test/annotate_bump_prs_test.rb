# typed: false
# frozen_string_literal: true

# Tests for `bin/annotate-bump-prs`, bump.yml's comment step, against a stub `gh` on PATH. The stub
# answers from files in a fixtures directory and logs every call and comment body.
#
# Run with `brew ruby test/annotate_bump_prs_test.rb`.

require "open3"
require "tmpdir"
require_relative "support"

ANNOTATE_SCRIPT = File.expand_path("../bin/annotate-bump-prs", __dir__).freeze

STUB_GH = <<~SH
  #!/bin/bash
  echo "$*" >> "$FIXTURES/log"
  case "$1 $2" in
    "pr list") [[ -e "$FIXTURES/pr-list-fails" ]] && exit 1; cat "$FIXTURES/prs" ;;
    "pr diff") cat "$FIXTURES/diff" ;;
    "pr comment") cat "${@: -1}" >> "$FIXTURES/bodies"; [[ ! -e "$FIXTURES/comment-fails-$3" ]] ;;
    "pr view") [[ -e "$FIXTURES/commented-$3" ]] && echo 1 || echo 0 ;;
  esac
SH

# Runs the script against `prs` (lines of "number branch"); returns [success?, calls made, comment text].
def annotate(prs, cask: "blackmagic-x", to: "1.2", failing: [], commented: [], pr_list_fails: false)
  Dir.mktmpdir do |dir|
    File.write("#{dir}/gh", STUB_GH)
    File.chmod(0755, "#{dir}/gh")
    File.write("#{dir}/prs", prs.join("\n"))
    File.write("#{dir}/diff", "+++ b/Casks/#{cask}.rb\n-  version \"1.1\"\n+  version \"#{to}\"\n")
    failing.each { |pr| File.write("#{dir}/comment-fails-#{pr}", "") }
    commented.each { |pr| File.write("#{dir}/commented-#{pr}", "") }
    File.write("#{dir}/pr-list-fails", "") if pr_list_fails
    env = { "PATH" => "#{dir}:#{ENV.fetch("PATH")}", "FIXTURES" => dir, "REPO" => "o/r", "TAP" => "o/t" }
    _, status = Open3.capture2e(env, ANNOTATE_SCRIPT)
    calls = File.exist?("#{dir}/log") ? File.readlines("#{dir}/log", chomp: true) : []
    body = File.exist?("#{dir}/bodies") ? File.read("#{dir}/bodies") : ""
    [status.success?, calls, body]
  end
end

def commented(calls) = calls.grep(/^pr comment/).map { |c| c[/comment (\d+)/, 1] }

puts "\nannotate-bump-prs"

check("a bump PR gets the comment, and CI is left to the factory loop") do
  ok, calls, body = annotate(["7 bump-blackmagic-x-1.2"])
  ok && commented(calls) == ["7"] && calls.grep(/^(workflow|run) /).empty? &&
    body.include?("the loop merges a same-major bump by itself") && body.exclude?("Major version")
end

check("a major bump adds the macOS minimum check") do
  ok, _, body = annotate(["7 bump-blackmagic-x-2.0"], to: "2.0")
  ok && body.include?("Major version (1.1 → 2.0)")
end

check("a cask that CI cannot install gets the local install command instead") do
  ok, _, body = annotate(["7 bump-blackmagic-cintel-1.2"], cask: "blackmagic-cintel")
  ok && body.include?("brew install --cask o/t/blackmagic-cintel") && body.exclude?("by itself")
end

check("a PR that already has the comment does not get another") do
  ok, calls = annotate(["7 bump-a-1", "9 bump-b-1"], commented: ["7"])
  ok && commented(calls) == ["9"]
end

check("non-bump PRs are ignored") do
  ok, calls = annotate(["8 feature"])
  ok && commented(calls).empty?
end

check("a failed comment fails the step but still processes the other PRs") do
  ok, calls = annotate(["7 bump-a-1", "9 bump-b-1"], failing: ["7"])
  !ok && commented(calls) == ["7", "9"]
end

check("a failed PR snapshot fails the step and comments nothing") do
  ok, calls = annotate([], pr_list_fails: true)
  !ok && commented(calls).empty?
end

check("no open PRs is a successful no-op") do
  ok, calls = annotate([])
  ok && commented(calls).empty?
end

report_failures!
