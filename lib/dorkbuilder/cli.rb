module Dorkbuilder
  module Cli
    PROGRAM = "dorkbuilder".freeze

    HELP = <<~TEXT.freeze
      #{PROGRAM} #{VERSION} - search engine dork builder and query runner

      Usage:
        #{PROGRAM} profiles [-q] [--json]
        #{PROGRAM} build -p PROFILE -d DOMAIN [--json] [-o FILE]
        #{PROGRAM} build --raw TEMPLATE [--vars K=V]... [--json] [-o FILE]
        #{PROGRAM} run -p PROFILE -d DOMAIN [--engine URL] [-n COUNT] [--json] [-q] [-o FILE]
        #{PROGRAM} run --raw TEMPLATE [--vars K=V] [--engine URL] [-n COUNT] [--json] [-q] [-o FILE]
        #{PROGRAM} listlinks -f FILE [--json] [-n COUNT] [-o FILE]
        #{PROGRAM} -h | -version

      Commands:
        profiles   list built-in dork profiles and template counts
        build      expand profile templates or a raw template into queries
        run        send queries to an engine endpoint and extract result links
        listlinks  parse a local HTML file and print extracted links

      Options:
        -p PROFILE        built-in dork profile (see profiles)
        -d DOMAIN         domain substituted into {DOMAIN} placeholders
        --raw TEMPLATE    raw dork template with {VAR} placeholders
        --vars K=V        set a template variable, repeatable
        --engine URL      engine endpoint template, {QUERY} is replaced with the
                          encoded query (default: POST #{Engine::DEFAULT_URL})
        -n COUNT          cap result links per query (default: #{Runner::DEFAULT_LIMIT})
        --json            emit machine readable JSON
        -q                quiet output, drop headers and descriptions
        -o FILE           write output to FILE instead of stdout
        -f FILE           input HTML file for listlinks
        -version          print version
        -h, --help        show this help

      Only use #{PROGRAM} against systems you own or are authorised to assess.
    TEXT

    module_function

    def run(argv)
      options = Options.parse(argv)
      return stdout_and_exit(HELP, 0) if options.help?
      return stdout_and_exit("#{PROGRAM} #{VERSION}\n", 0) if options.version?

      dispatch(options)
    rescue Options::UsageError => e
      warn "#{PROGRAM}: #{e.message}"
      warn "run #{PROGRAM} -h for usage"
      2
    rescue UnknownProfileError => e
      warn "#{PROGRAM}: #{e.message}"
      2
    rescue Error => e
      warn "#{PROGRAM}: #{e.message}"
      1
    rescue Errno::ENOENT => e
      warn "#{PROGRAM}: #{e.message}"
      1
    end

    def dispatch(options)
      case options.command
      when "profiles" then cmd_profiles(options)
      when "build" then cmd_build(options)
      when "run" then cmd_run(options)
      when "listlinks" then cmd_listlinks(options)
      end
    end

    def cmd_profiles(options)
      names = Profiles.names
      text = if options.json?
        Output.json(names.map do |name|
          definition = Profiles.get(name)
          { "name" => name, "description" => definition[:description], "templates" => definition[:templates].length }
        end)
      else
        Output.profiles(names, quiet: options.quiet?)
      end
      Output.emit(text, outfile: options.outfile)
      0
    end

    def cmd_build(options)
      queries = resolve_queries(options)
      text = if options.json?
        Output.json(build_payload(options, queries))
      else
        Output.build(queries)
      end
      Output.emit(text, outfile: options.outfile)
      0
    end

    def cmd_run(options)
      queries = resolve_queries(options)
      results = Runner.run(queries, engine: options.engine, limit: options.limit || Runner::DEFAULT_LIMIT)
      results.each do |result|
        warn "#{PROGRAM}: query failed (#{result['query']}): #{result['error']}" if result["error"]
      end
      text = options.json? ? Output.json(results) : Output.run(results, quiet: options.quiet?)
      Output.emit(text, outfile: options.outfile)
      results.any? { |result| result["error"] } ? 1 : 0
    end

    def cmd_listlinks(options)
      html = File.read(options.inputfile)
      links = Parser.extract(html)
      links = links.first(options.limit) if options.limit
      text = options.json? ? Output.json(links) : Output.links(links)
      Output.emit(text, outfile: options.outfile)
      0
    end

    def resolve_queries(options)
      if options.raw
        [Builder.raw(options.raw, vars: options.vars)]
      else
        Builder.profile(options.profile, options.domain)
      end
    end

    def build_payload(options, queries)
      payload = { "queries" => queries }
      if options.raw
        payload["raw"] = options.raw
        payload["vars"] = options.vars
      else
        payload["profile"] = options.profile
        payload["domain"] = options.domain
      end
      payload
    end

    def stdout_and_exit(text, code)
      $stdout.puts(text)
      code
    end
  end
end
