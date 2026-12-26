require "minitest/autorun"
require "open3"
require "json"
require_relative "../lib/dorkbuilder"
require_relative "support/loopbackengine"

module Dorkbuilder
  class CliTest < Minitest::Test
    BIN = File.expand_path("../bin/dorkbuilder", __dir__).freeze
    PAGE_FIXTURE = File.expand_path("fixtures/page.html", __dir__).freeze
    ENGINE_FIXTURE = File.read(File.expand_path("fixtures/engine.html", __dir__)).freeze

    def invoke(*args)
      Open3.capture3(RbConfig.ruby, BIN, *args)
    end

    def test_version_flag_prints_version
      out, _err, status = invoke("-version")
      assert(status.success?)
      assert_equal("dorkbuilder 0.1.0\n", out)
    end

    def test_help_flag_prints_commands
      out, _err, status = invoke("-h")
      assert(status.success?)
      %w[profiles build run listlinks --engine --vars listlinks].each do |needle|
        assert_includes(out, needle)
      end
    end

    def test_no_arguments_exits_nonzero
      _out, err, status = invoke
      refute(status.success?)
      assert_match(/no command given/, err)
    end

    def test_unknown_command_exits_nonzero
      _out, err, status = invoke("frobnicate")
      refute(status.success?)
      assert_match(/unknown command: frobnicate/, err)
    end

    def test_unknown_option_exits_nonzero
      _out, err, status = invoke("profiles", "--bogus")
      refute(status.success?)
      assert_match(/unknown option: --bogus/, err)
    end

    def test_profiles_command_lists_all_ten_profiles
      out, _err, status = invoke("profiles")
      assert(status.success?)
      Profiles.names.each { |name| assert_match(/\b#{name}\b/, out) }
    end

    def test_profiles_quiet_prints_names_only
      out, _err, status = invoke("profiles", "-q")
      assert(status.success?)
      assert_equal(Profiles.names, out.split("\n"))
    end

    def test_profiles_json_decodes
      out, _err, status = invoke("profiles", "--json")
      assert(status.success?)
      data = JSON.parse(out)
      assert_operator(data.length, :>=, 10)
      entry = data.find { |item| item["name"] == "wordpress" }
      assert_equal(7, entry["templates"])
      refute_empty(entry["description"])
    end

    def test_build_profile_substitution_is_exact
      out, _err, status = invoke("build", "-p", "wordpress", "-d", "target.example")
      assert(status.success?)
      expected = [
        "site:target.example inurl:wp-content",
        "site:target.example inurl:wp-admin",
        "site:target.example inurl:wp-config",
        "site:target.example inurl:readme.html",
        "site:target.example intitle:\"Index of\" wp-content/uploads",
        "site:target.example filetype:sql intext:\"wp_users\"",
        "cache:target.example inurl:wp-login.php"
      ]
      assert_equal(expected.join("\n") + "\n", out)
    end

    def test_build_profile_json_decodes
      out, _err, status = invoke("build", "-p", "wordpress", "-d", "target.example", "--json")
      assert(status.success?)
      data = JSON.parse(out)
      assert_equal("wordpress", data["profile"])
      assert_equal("target.example", data["domain"])
      assert_equal(7, data["queries"].length)
      data["queries"].each do |query|
        assert_includes(query, "target.example")
        refute_includes(query, "{DOMAIN}")
      end
    end

    def test_build_is_deterministic_across_invocations
      first = invoke("build", "-p", "drupal", "-d", "corp.example").first
      second = invoke("build", "-p", "drupal", "-d", "corp.example").first
      assert_equal(first, second)
      refute_empty(first)
    end

    def test_build_raw_vars_expansion_is_exact
      out, _err, status = invoke("build", "--raw", "inurl:{PATH} intitle:index.of", "--vars", "PATH=admin")
      assert(status.success?)
      assert_equal("inurl:admin intitle:index.of\n", out)
    end

    def test_build_raw_json_includes_vars
      out, _err, status = invoke("build", "--raw", "site:{DOMAIN} inurl:{PATH}", "--vars", "PATH=admin", "--json")
      assert(status.success?)
      data = JSON.parse(out)
      assert_equal("site:{DOMAIN} inurl:{PATH}", data["raw"])
      assert_equal({ "PATH" => "admin" }, data["vars"])
      assert_equal(["site:{DOMAIN} inurl:admin"], data["queries"])
    end

    def test_build_unknown_profile_exits_nonzero
      _out, err, status = invoke("build", "-p", "ghost", "-d", "target.example")
      refute(status.success?)
      assert_match(/unknown profile: ghost/, err)
      assert_match(/wordpress/, err)
    end

    def test_build_profile_requires_domain
      _out, err, status = invoke("build", "-p", "wordpress")
      refute(status.success?)
      assert_match(/-d DOMAIN is required/, err)
    end

    def test_build_rejects_raw_combined_with_profile
      _out, err, status = invoke("build", "-p", "wordpress", "-d", "x.example", "--raw", "site:{DOMAIN}")
      refute(status.success?)
      assert_match(/cannot combine/, err)
    end

    def test_listlinks_extracts_exact_fixture_links
      out, _err, status = invoke("listlinks", "-f", PAGE_FIXTURE)
      assert(status.success?)
      expected = [
        "http://target.example/one",
        "http://target.example/two",
        "https://other.example/dir/three",
        "http://bare.example/four",
        "https://target.example/six"
      ]
      assert_equal(expected.join("\n") + "\n", out)
    end

    def test_listlinks_json_decodes
      out, _err, status = invoke("listlinks", "-f", PAGE_FIXTURE, "--json")
      assert(status.success?)
      assert_equal(5, JSON.parse(out).length)
    end

    def test_listlinks_missing_file_exits_nonzero
      _out, err, status = invoke("listlinks", "-f", "/nonexistent/page.html")
      refute(status.success?)
      refute_empty(err)
    end

    def test_listlinks_requires_file_option
      _out, err, status = invoke("listlinks")
      refute(status.success?)
      assert_match(/-f file is required/, err)
    end

    def test_run_against_local_engine_returns_deduped_links_and_encoded_query
      engine = LoopbackEngine.new(response_body: ENGINE_FIXTURE)
      url = "http://127.0.0.1:#{engine.port}/search?q={QUERY}"
      out, err, status = invoke("run", "-p", "wordpress", "-d", "target.example", "--engine", url, "--json", "-n", "10")
      assert(status.success?, "run exited nonzero: #{err}")
      results = JSON.parse(out)
      assert_equal(7, results.length)
      results.each do |result|
        assert_includes(result["query"], "target.example")
        assert_nil(result["error"])
        assert_equal(["http://target.example/alpha", "http://target.example/beta"], result["links"])
      end
      raws = engine.query_strings
      assert_equal(7, raws.length)
      assert_includes(raws.first, "q=site%3Atarget.example+inurl%3Awp-content")
      raws.each do |raw|
        assert_includes(raw, "%3A", "query must be percent encoded")
        refute_includes(raw, ":target.example")
      end
    ensure
      engine.stop if engine
    end

    def test_run_quiet_text_mode_prints_links_only
      engine = LoopbackEngine.new(response_body: ENGINE_FIXTURE)
      url = "http://127.0.0.1:#{engine.port}/search?q={QUERY}"
      out, err, status = invoke("run", "-p", "documents", "-d", "target.example", "--engine", url, "-q")
      assert(status.success?, "run exited nonzero: #{err}")
      lines = out.split("\n")
      assert_equal(12, lines.length)
      lines.each { |line| assert_match(/\Ahttp/, line, "quiet mode must only print links") }
    ensure
      engine.stop if engine
    end

    def test_run_engine_failure_reports_error_and_exits_nonzero
      out, err, status = invoke("run", "-p", "documents", "-d", "target.example", "--engine", "http://127.0.0.1:1/?q={QUERY}", "--json")
      refute(status.success?)
      results = JSON.parse(out)
      refute_nil(results.first["error"])
      assert_match(/query failed/, err)
    end

    def test_output_flag_writes_queries_to_file
      path = File.join(Dir.tmpdir, "dorkbuilder-cli-#{$PROCESS_ID}.txt")
      out, _err, status = invoke("build", "-p", "backups", "-d", "target.example", "-o", path)
      assert(status.success?)
      assert_empty(out)
      written = File.read(path)
      assert_equal(Builder.profile("backups", "target.example").join("\n") + "\n", written)
    ensure
      File.delete(path) if path && File.exist?(path)
    end
  end
end
