require "net/http"
require "uri"

module Dorkbuilder
  module Engine
    DEFAULT_URL = "https://html.duckduckgo.com/html/".freeze
    QUERY_TOKEN = "{QUERY}".freeze
    USER_AGENT = "dorkbuilder/#{Dorkbuilder::VERSION}".freeze

    module_function

    def plan(query, engine: nil)
      template = engine.to_s
      if template.strip.empty?
        uri = URI.parse(DEFAULT_URL)
        body = "q=#{encoded(query)}"
        return { method: :post, uri: uri, body: body }
      end
      if template.include?(QUERY_TOKEN)
        uri = URI.parse(template.gsub(QUERY_TOKEN) { encoded(query) })
      else
        separator = template.include?("?") ? "&" : "?"
        uri = URI.parse("#{template}#{separator}q=#{encoded(query)}")
      end
      { method: :get, uri: uri, body: nil }
    end

    def encoded(query)
      URI.encode_www_form_component(query.to_s)
    end

    def fetch(query, engine: nil, timeout: 15, redirect_limit: 5)
      execute(plan(query, engine: engine), timeout: timeout, redirect_limit: redirect_limit)
    end

    def execute(plan, timeout: 15, redirect_limit: 5)
      redirects = 0
      current = plan
      loop do
        response = perform(current, timeout)
        if response.is_a?(Net::HTTPRedirection) && response["location"]
          raise Error, "too many engine redirects" if redirects >= redirect_limit

          redirects += 1
          location = URI.join(current[:uri].to_s, response["location"]).to_s
          current = { method: :get, uri: URI.parse(location), body: nil }
          next
        end
        raise Error, "engine returned #{response.code} for #{current[:uri]}" unless response.is_a?(Net::HTTPSuccess)

        return response.body.to_s.dup.force_encoding(Encoding::UTF_8)
      end
    end

    def perform(plan, timeout)
      uri = plan[:uri]
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = timeout
      http.read_timeout = timeout
      request = build_request(plan, uri)
      http.request(request)
    rescue SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Timeout::Error, Net::OpenTimeout, Net::ReadTimeout, OpenSSL::SSL::SSLError => e
      raise Error, "engine request failed: #{e.message}"
    end

    def build_request(plan, uri)
      if plan[:method] == :post
        request = Net::HTTP::Post.new(uri.request_uri)
        request["Content-Type"] = "application/x-www-form-urlencoded"
        request.body = plan[:body]
        request
      else
        Net::HTTP::Get.new(uri.request_uri)
      end
    end
  end
end
