require "minitest/autorun"
require_relative "../lib/dorkbuilder"

module Dorkbuilder
  class ParserTest < Minitest::Test
    FIXTURE_PATH = File.expand_path("fixtures/page.html", __dir__)

    def test_fixture_extraction_is_exact
      html = File.read(FIXTURE_PATH)
      links = Parser.extract(html)
      expected = [
        "http://target.example/one",
        "http://target.example/two",
        "https://other.example/dir/three",
        "http://bare.example/four",
        "https://target.example/six"
      ]
      assert_equal(expected, links)
    end

    def test_extraction_dedupes_while_preserving_first_seen_order
      html = %q(<a href="http://a.example/x">1</a><a href="http://a.example/x">2</a><a href="http://b.example/y">3</a>)
      assert_equal(["http://a.example/x", "http://b.example/y"], Parser.extract(html))
    end

    def test_fragment_only_difference_is_deduped
      html = %q(<a href="http://a.example/x">1</a><a href="http://a.example/x#top">2</a>)
      assert_equal(["http://a.example/x"], Parser.extract(html))
    end

    def test_redirect_wrapper_is_unwrapped
      html = "<a href=\"https://engine.example/l/?uddg=https%3A%2F%2Fa.example%2Fdeep&rut=zz\">w</a>"
      assert_equal(["https://a.example/deep"], Parser.extract(html))
    end

    def test_ignored_schemes_are_dropped
      html = %q(<a href="javascript:alert(1)">j</a><a href="mailto:a@b.example">m</a><a href="tel:+123">t</a><a href="data:text/plain,x">d</a>)
      assert_empty(Parser.extract(html))
    end

    def test_relative_links_resolve_against_base
      html = %q(<a href="/admin">a</a><a href="page.html">p</a>)
      links = Parser.extract(html, base: "http://target.example/results/index.html")
      assert_equal(["http://target.example/admin", "http://target.example/results/page.html"], links)
    end

    def test_protocol_relative_links_inherit_base_scheme
      html = %q(<a href="//cdn.example/lib.js">c</a>)
      links = Parser.extract(html, base: "https://engine.example/x")
      assert_equal(["https://cdn.example/lib.js"], links)
    end

    def test_without_base_relative_links_are_kept_raw
      html = %q(<a href="/admin">a</a>)
      assert_equal(["/admin"], Parser.extract(html))
    end

    def test_quoted_variants_are_supported
      html = %q(<A HREF='http://one.example/a'>1</A><a href="http://two.example/b">2</a><a href=http://three.example/c>3</a>)
      assert_equal(["http://one.example/a", "http://two.example/b", "http://three.example/c"], Parser.extract(html))
    end

    def test_empty_input_yields_no_links
      assert_empty(Parser.extract(""))
      assert_empty(Parser.extract(nil))
      assert_empty(Parser.extract("<p>no anchors here</p>"))
    end
  end
end
