require "minitest/autorun"
require_relative "../lib/dorkbuilder"
require_relative "support/loopbackengine"

module Dorkbuilder
  class RunnerTest < Minitest::Test
    FIXTURE_HTML = File.read(File.expand_path("fixtures/engine.html", __dir__)).freeze

    def setup
      @engine = LoopbackEngine.new(response_body: FIXTURE_HTML)
      @engine_url = "http://127.0.0.1:#{@engine.port}/search?q={QUERY}"
    end

    def teardown
      @engine.stop
    end

    def test_runner_dedupes_links_returned_by_local_engine
      results = Runner.run(["site:target.example inurl:wp-content"], engine: @engine_url)
      assert_equal(1, results.length)
      result = results.first
      assert_nil(result["error"])
      assert_equal(["http://target.example/alpha", "http://target.example/beta"], result["links"])
    end

    def test_runner_caps_links_at_limit
      results = Runner.run(["site:target.example inurl:wp-content"], engine: @engine_url, limit: 1)
      assert_equal(["http://target.example/alpha"], results.first["links"])
    end

    def test_runner_sends_percent_encoded_query
      Runner.run(["site:target.example inurl:wp-admin"], engine: @engine_url)
      raw = @engine.last_query_string
      assert_includes(raw, "q=site%3Atarget.example+inurl%3Awp-admin")
      refute_includes(raw, "site:target.example")
    end

    def test_runner_echoes_each_query_to_local_engine
      queries = ["site:target.example inurl:one", "site:target.example inurl:two"]
      Runner.run(queries, engine: @engine_url)
      assert_equal(2, @engine.request_count)
    end

    def test_runner_default_limit_is_ten
      assert_equal(10, Runner::DEFAULT_LIMIT)
      results = Runner.run(["site:target.example x"], engine: @engine_url, limit: 500)
      assert_equal(2, results.first["links"].length)
    end

    def test_runner_collects_engine_errors_without_raising
      results = Runner.run(["site:target.example x"], engine: "http://127.0.0.1:1/?q={QUERY}", timeout: 1)
      refute_nil(results.first["error"])
      assert_empty(results.first["links"])
    end

    def test_output_run_renders_query_headers_and_links
      results = [
        { "query" => "q1", "links" => ["http://a.example/1", "http://a.example/2"], "error" => nil },
        { "query" => "q2", "links" => ["http://b.example/1"], "error" => nil }
      ]
      text = Output.run(results)
      assert_equal("== q1\nhttp://a.example/1\nhttp://a.example/2\n== q2\nhttp://b.example/1", text)
    end

    def test_output_run_quiet_drops_headers
      results = [{ "query" => "q1", "links" => ["http://a.example/1"], "error" => nil }]
      assert_equal("http://a.example/1", Output.run(results, quiet: true))
    end

    def test_output_profiles_lists_names_and_counts
      text = Output.profiles(["wordpress", "drupal"])
      assert_match(/\Awordpress\s+WordPress installs.*\(7 templates\)\n/, text)
      assert_equal(%w[wordpress drupal], Output.profiles(%w[wordpress drupal], quiet: true).split("\n"))
    end

    def test_output_json_generation_decodes_roundtrip
      data = [{ "query" => "q", "links" => ["http://a.example/1"], "error" => nil }]
      decoded = JSON.parse(Output.json(data))
      assert_equal(data, decoded)
    end

    def test_output_emit_writes_to_file_with_trailing_newline
      path = File.join(Dir.tmpdir, "dorkbuilder-output-#{$PROCESS_ID}.txt")
      Output.emit("line1\nline2", outfile: path)
      assert_equal("line1\nline2\n", File.read(path))
    ensure
      File.delete(path) if path && File.exist?(path)
    end
  end
end
