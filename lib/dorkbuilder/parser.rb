require "uri"

module Dorkbuilder
  module Parser
    ANCHOR_PATTERN = /<a\b[^>]*?\shref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/i.freeze
    IGNORED_SCHEMES = /\A(?:javascript:|mailto:|tel:|data:|#)/i.freeze
    REDIRECT_PARAM = "uddg".freeze

    module_function

    def extract(html, base: nil)
      links = []
      html.to_s.scan(ANCHOR_PATTERN) do |double, single, bare|
        raw = [double, single, bare].compact.first
        next if raw.nil? || raw.empty? || IGNORED_SCHEMES.match?(raw)

        link = unwrap_redirect(strip_fragment(raw))
        link = absolutize(link, base)
        next if link.nil? || link.empty?
        next if links.include?(link)

        links << link
      end
      links
    end

    def strip_fragment(link)
      index = link.index("#")
      index ? link[0, index] : link
    end

    def unwrap_redirect(link)
      marker = "#{REDIRECT_PARAM}="
      position = link.index(marker)
      return link unless position

      encoded = link[position + marker.length..]
      encoded = encoded.split("&").first.to_s
      decoded = URI.decode_www_form_component(encoded)
      decoded.empty? ? link : decoded
    end

    def absolutize(link, base)
      return link if base.nil?
      return link if link =~ /\A[a-z][a-z0-9+.-]*:/i

      if link.start_with?("//")
        scheme = URI.parse(base.to_s).scheme
        return link if scheme.nil?

        return "#{scheme}:#{link}"
      end
      URI.join(base.to_s, link).to_s
    rescue URI::Error
      link
    end
  end
end
