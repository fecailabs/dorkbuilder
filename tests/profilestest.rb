require "minitest/autorun"
require_relative "../lib/dorkbuilder"

module Dorkbuilder
  class ProfilesTest < Minitest::Test
    OPERATORS = ["site:", "inurl:", "intitle:", "filetype:", "intext:", "cache:"].freeze

    def test_at_least_ten_profiles_are_built_in
      assert_operator(Profiles.names.length, :>=, 10, "expected at least 10 profiles")
    end

    def test_expected_profile_names_exist
      expected = %w[wordpress drupal gitlab jenkins cameras documents backups envfiles sqlfiles adminpanels]
      expected.each do |name|
        assert(Profiles.exist?(name), "missing built-in profile: #{name}")
      end
    end

    def test_every_profile_has_at_least_five_templates
      Profiles.all.each do |name, definition|
        assert_operator(definition[:templates].length, :>=, 5, "profile #{name} has fewer than 5 templates")
      end
    end

    def test_every_template_contains_at_least_one_operator
      Profiles.all.each do |name, definition|
        definition[:templates].each do |template|
          matched = OPERATORS.any? { |operator| template.include?(operator) }
          assert(matched, "profile #{name} template lacks an operator: #{template}")
        end
      end
    end

    def test_templates_expose_domain_placeholder_where_expected
      assert_includes(Profiles.get("wordpress")[:templates].first, "{DOMAIN}")
      assert_includes(Profiles.get("adminpanels")[:templates].first, "{DOMAIN}")
    end

    def test_each_profile_has_a_description
      Profiles.all.each do |name, definition|
        refute_empty(definition[:description].to_s.strip, "profile #{name} lacks a description")
      end
    end

    def test_fetch_returns_definition_for_known_profile
      definition = Profiles.fetch("wordpress")
      assert_equal("WordPress installs, plugins, misconfigurations and uploads", definition[:description])
    end

    def test_fetch_raises_for_unknown_profile
      error = assert_raises(UnknownProfileError) { Profiles.fetch("nosuchprofile") }
      assert_match(/unknown profile: nosuchprofile/, error.message)
    end

    def test_get_returns_nil_for_unknown_profile
      assert_nil(Profiles.get("nosuchprofile"))
      refute(Profiles.exist?("nosuchprofile"))
    end
  end
end
