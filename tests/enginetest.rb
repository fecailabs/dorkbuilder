require "minitest/autorun"
require_relative "../lib/dorkbuilder"

module Dorkbuilder
  class EngineTest < Minitest::Test
    def test_default_plan_posts_to_duckduckgo_html_endpoint
      plan = Engine.plan("site:target.example inurl:wp-content")
      assert_equal(:post, plan[:method])
      assert_equal("html.duckduckgo.com", plan[:uri].host)
      assert_equal("/html/", plan[:uri].path)
    end

    def test_default_plan_encodes_query_into_form_body
      plan = Engine.plan("site:target.example inurl:wp-admin")
      assert_equal("q=site%3Atarget.example+inurl%3Awp-admin", plan[:body])
    end

    def test_custom_engine_template_substitutes_encoded_query
      plan = Engine.plan("site:target.example filetype:sql", engine: "http://127.0.0.1:8099/search?q={QUERY}")
      assert_equal(:get, plan[:method])
      assert_equal("/search?q=site%3Atarget.example+filetype%3Asql", plan[:uri].request_uri)
    end

    def test_custom_engine_template_without_token_appends_query_parameter
      plan = Engine.plan("site:target.example", engine: "http://127.0.0.1:8099/search")
      assert_equal("/search?q=site%3Atarget.example", plan[:uri].request_uri)
      plan_with_query = Engine.plan("site:target.example", engine: "http://127.0.0.1:8099/search?fmt=html")
      assert_equal("/search?fmt=html&q=site%3Atarget.example", plan_with_query[:uri].request_uri)
    end

    def test_encoding_uses_form_component_rules
      assert_equal("intitle%3A%22Index+of%22+backup", Engine.encoded("intitle:\"Index of\" backup"))
    end

    def test_default_engine_constant_points_at_duckduckgo
      assert_equal("https://html.duckduckgo.com/html/", Engine::DEFAULT_URL)
    end

    def test_user_agent_carries_version
      assert_equal("dorkbuilder/#{Dorkbuilder::VERSION}", Engine::USER_AGENT)
    end
  end
end
