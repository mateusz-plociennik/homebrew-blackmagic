# typed: false
# frozen_string_literal: true

require "json"
require "open3"
# The tap test runner preloads Set, but this module also runs as a standalone Ruby script.
# rubocop:disable Lint/RedundantRequireStatement
require "set" unless defined?(Set)
# rubocop:enable Lint/RedundantRequireStatement

require_relative "bmd_catalog"
require_relative "bmd_skip_list"

# Reports Blackmagic products that have neither a cask nor a recorded reason to stay uncasked. See
# #11. Run by `bump.yml` or by hand: files at most one issue per run, and only for products that no
# open issue tracks yet. Closed issues do not count: a product that will never get a cask belongs in
# the skip-list. Reuses `BmdCatalog`'s catalog read (#10's second entry point on the same script);
# `lib/bmd_catalog.rb` is unchanged by this.
module BmdProductReport
  ISSUE_TITLE = "New Blackmagic products with no cask"
  COVERAGE_TITLE_PREFIX = "Cask coverage: "

  class ReportError < StandardError; end

  class << self
    # ---------------------------------------------------------------------
    # Pure — grouping and diffing logic. Covered by test/bmd_product_report_test.rb.
    # ---------------------------------------------------------------------

    # Every mac-shipping release, grouped into products: those matching `BmdSkipList::SKIP_REGEXES`
    # are dropped release-by-release *before* grouping (so a beta build's trailing digits never leak
    # into a base product name), everything else groups under its name with the trailing
    # `<version>(?: Update)?` stripped. Each product carries its release count and its latest release
    # (by `numericDate`) — what a human needs to triage, per #11.
    def products(releases)
      grouped = Hash.new { |h, k| h[k] = [] }

      releases.each do |release|
        name = release["name"].to_s
        next if release.dig("urls", BmdCatalog::PLATFORM).blank?
        next if BmdSkipList::SKIP_REGEXES.any? { |regex| name.match?(regex) }

        base = name[/\A(.+) #{BmdCatalog::VERSION_PATTERN}#{BmdCatalog::OPTIONAL_SUFFIX}\z/o, 1]
        next if base.nil?

        grouped[base] << release
      end

      grouped.transform_values { |group| { count: group.size, latest: group.max_by { |r| r["numericDate"].to_i } } }
    end

    # Products with neither a cask (`existing_products`, the catalog product names `Casks/*.rb`
    # already carry in their `data:` stanza) nor a skip-list entry.
    def missing(releases, existing_products)
      products(releases).reject do |name, _info|
        existing_products.include?(name) || BmdSkipList::SKIP_PRODUCTS.key?(name)
      end
    end

    # The catalog product names already carried by a cask's `data: { "product" => "..." }` stanza.
    def existing_products(casks_dir)
      Dir.glob(File.join(casks_dir, "*.rb")).flat_map do |path|
        File.read(path).scan(/"product"\s*=>\s*"([^"]+)"/).flatten
      end.to_set
    end

    def render_issue_body(missing)
      rows = missing.sort.map do |name, info|
        release = info[:latest]
        "| #{name} | #{info[:count]} | #{release["name"]} | #{release["date"]} | " \
          "#{release["requiresRegistration"]} | #{release["requiresTermsAndConditions"]} | " \
          "#{release["relatedFamilies"]&.first} |"
      end

      <<~BODY
        Products in Blackmagic's catalog with neither a cask nor a `lib/bmd_skip_list.rb` entry.

        | Product | Releases | Latest release | Date | Registration | Terms | Family |
        |---|---|---|---|---|---|---|
        #{rows.join("\n")}

        Bootstrap with `brew ruby bin/generate-cask "<Product Name>"` (#10) and install-verify (#12).
        Before you close this issue, give each product a cask, a skip-list entry or its own open
        `#{COVERAGE_TITLE_PREFIX}<Product Name>` issue. Otherwise the next run reports it again.
      BODY
    end

    # ---------------------------------------------------------------------
    # Impure — network (catalog + GitHub CLI) and filesystem.
    # ---------------------------------------------------------------------

    def run(casks_dir: nil, timeout: nil)
      casks_dir ||= File.expand_path("../Casks", __dir__)
      releases = BmdCatalog.releases(timeout:)
      missing_products = missing(releases, existing_products(casks_dir))

      if missing_products.empty?
        puts "No products found with neither a cask nor a skip-list entry."
      else
        report(missing_products)
      end
    end

    private

    def report(missing_products)
      untracked = missing_products.except(*tracked_products)
      if untracked.empty?
        puts "Nothing to report: open issues already track all #{missing_products.size} product(s) with no cask."
        return
      end

      body = render_issue_body(untracked)
      puts gh("issue", "create", "--title", ISSUE_TITLE, "--body-file", "-", stdin: body)
    end

    # `brew ruby` resets `PATH` to system directories, which hides a Homebrew-installed `gh`.
    def gh_path(paths = ORIGINAL_PATHS) = which("gh", paths)&.to_s || "gh"

    # `brew` also drops `GH_TOKEN` and `GH_REPO`, so `bump.yml` passes them with a `HOMEBREW_` prefix.
    # Without them, `gh` uses its own login and the checkout's remote.
    def gh_env = %w[GH_TOKEN GH_REPO].to_h { |name| [name, ENV.fetch("HOMEBREW_#{name}", nil)] }.compact

    # Raises `ReportError` on a nonzero exit, so a failed lookup never reads as "no issues".
    def gh(*args, stdin: nil)
      out, err, status = Open3.capture3(gh_env, gh_path, *args, stdin_data: stdin.to_s)
      return out if status.success?

      command = args.first(2).join(" ")
      raise ReportError, "gh #{command} failed (#{status.exitstatus}): #{err.strip}"
    rescue SystemCallError => e
      command = args.first(2).join(" ")
      raise ReportError, "gh #{command} failed: #{e.message}"
    end

    def gh_json(*args)
      data = JSON.parse(gh(*args))
      command = args.first(2).join(" ")
      raise ReportError, "gh #{command} returned #{data.class}, not Array" unless data.is_a?(Array)

      data
    rescue JSON::ParserError => e
      command = args.first(2).join(" ")
      raise ReportError, "gh #{command} returned invalid JSON: #{e.message}"
    end

    # Products with an open `Cask coverage: <Product>` issue, or listed in any open report. No
    # `--search`: its index lags behind, and a missed issue means a duplicate.
    def tracked_products
      gh_json("issue", "list", "--state", "open", "--limit", "1000", "--json", "title,body").flat_map do |issue|
        title = issue["title"]
        next issue_products(issue["body"]) if title == ISSUE_TITLE

        title.start_with?(COVERAGE_TITLE_PREFIX) ? [title.delete_prefix(COVERAGE_TITLE_PREFIX)] : []
      end
    end

    def issue_products(body)
      body.to_s.lines.filter_map do |line|
        match = line.match(/\A\|\s+(.+?)\s+\|\s+\d+\s+\|/)
        match[1] if match
      end
    end
  end
end
