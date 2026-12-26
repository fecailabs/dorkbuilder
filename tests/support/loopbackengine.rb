require "socket"
require "uri"

module Dorkbuilder
  class LoopbackEngine
    attr_reader :port

    def initialize(response_body:, status: "200 OK", content_type: "text/html; charset=utf-8")
      @server = TCPServer.new("127.0.0.1", 0)
      @port = @server.addr[1]
      @response_body = response_body
      @status = status
      @content_type = content_type
      @requests = []
      @mutex = Mutex.new
      @thread = Thread.new { accept_loop }
    end

    def last_query_string
      @mutex.synchronize { @requests.last }
    end

    def query_strings
      @mutex.synchronize { @requests.dup }
    end

    def request_count
      @mutex.synchronize { @requests.length }
    end

    def stop
      @server.close unless @server.closed?
      @thread.join(1)
    end

    private

    def accept_loop
      loop do
        client = @server.accept
        handle(client)
      end
    rescue StandardError
      retry unless @server.closed?
    end

    def handle(client)
      path = read_request_path(client)
      @mutex.synchronize { @requests << path }
      query = decoded_query(path)
      body = @response_body.gsub("{QUERY}") { query }
      client.write(headers(body) + body)
    ensure
      client.close unless client.closed?
    end

    def read_request_path(client)
      line = client.gets("\r\n")
      target = line.to_s.split(" ")[1].to_s
      until (header = client.gets("\r\n")).nil? || header == "\r\n"
      end
      target
    end

    def decoded_query(path)
      raw = path[/\A[^?]*\?q=(.*)\z/m, 1].to_s
      URI.decode_www_form_component(raw)
    end

    def headers(body)
      "HTTP/1.1 #{@status}\r\nContent-Type: #{@content_type}\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n"
    end
  end
end
