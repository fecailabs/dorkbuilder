require "minitest/autorun"
require_relative "../lib/dorkbuilder"

module Dorkbuilder
  class BuilderTest < Minitest::Test
    def test_domain_substitution_is_exact
      queries = Builder.profile("wordpress", "target.example")
      expected = [
        "site:target.example inurl:wp-content",
        "site:target.example inurl:wp-admin",
        "site:target.example inurl:wp-config",
        "site:target.example inurl:readme.html",
        "site:target.example intitle:\"Index of\" wp-content/uploads",
        "site:target.example filetype:sql intext:\"wp_users\"",
        "cache:target.example inurl:wp-login.php"
      ]
      assert_equal(expected, queries)
    end

    def test_build_is_deterministic
      first = Builder.profile("documents", "target.example")
      second = Builder.profile("documents", "target.example")
      assert_equal(first, second)
      assert_equal(6, first.length)
    end

    def test_profile_expansion_replaces_every_domain_token
      Builder.profile("sqlfiles", "corp.example").each do |query|
        refute_includes(query, "{DOMAIN}")
        assert_includes(query, "corp.example")
      end
    end

    def test_raw_expansion_with_vars_is_exact
      query = Builder.raw("inurl:{PATH} intitle:index.of", vars: { "PATH" => "admin" })
      assert_equal("inurl:admin intitle:index.of", query)
    end

    def test_raw_expansion_supports_multiple_vars
      query = Builder.raw("site:{DOMAIN} filetype:{EXT} intext:{TERM}", vars: { "DOMAIN" => "a.example", "EXT" => "sql", "TERM" => "users" })
      assert_equal("site:a.example filetype:sql intext:users", query)
    end

    def test_raw_expansion_without_vars_leaves_placeholders_untouched
      query = Builder.raw("inurl:{PATH} intitle:index.of", vars: {})
      assert_equal("inurl:{PATH} intitle:index.of", query)
    end

    def test_expansion_is_literal_and_not_interpreted_as_replacement_pattern
      query = Builder.raw("site:{DOMAIN} intext:$0", vars: { "DOMAIN" => "\\w+.example" })
      assert_equal("site:\\w+.example intext:$0", query)
    end

    def test_profile_expansion_raises_for_unknown_profile
      error = assert_raises(UnknownProfileError) { Builder.profile("ghost", "target.example") }
      assert_match(/unknown profile: ghost/, error.message)
    end

    def test_expand_with_domain_and_vars_together
      query = Builder.expand("site:{DOMAIN} inurl:{PATH}", domain: "x.example", vars: { "PATH" => "backup" })
      assert_equal("site:x.example inurl:backup", query)
    end
  end
end
