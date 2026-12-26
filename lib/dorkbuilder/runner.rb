module Dorkbuilder
  module Runner
    DEFAULT_LIMIT = 10

    module_function

    def run(queries, engine: nil, limit: DEFAULT_LIMIT, timeout: 15)
      queries.map { |query| run_one(query, engine: engine, limit: limit, timeout: timeout) }
    end

    def run_one(query, engine:, limit:, timeout:)
      plan = Engine.plan(query, engine: engine)
      html = Engine.execute(plan, timeout: timeout)
      links = Parser.extract(html, base: plan[:uri]).first(limit)
      { "query" => query, "links" => links, "error" => nil }
    rescue Dorkbuilder::Error => e
      { "query" => query, "links" => [], "error" => e.message }
    end
  end
end
