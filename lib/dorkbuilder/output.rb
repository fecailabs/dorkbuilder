require "json"

module Dorkbuilder
  module Output
    module_function

    def emit(text, outfile: nil)
      if outfile && outfile != "-"
        File.write(outfile, text.end_with?("\n") ? text : "#{text}\n")
      else
        $stdout.puts(text) unless text.empty?
      end
    end

    def json(data)
      JSON.pretty_generate(data)
    end

    def profiles(names, quiet: false)
      return names.join("\n") if quiet

      width = names.map(&:length).max
      names.map do |name|
        definition = Profiles.get(name)
        "#{name.ljust(width)}  #{definition[:description]} (#{definition[:templates].length} templates)"
      end.join("\n")
    end

    def build(queries)
      queries.join("\n")
    end

    def run(results, quiet: false)
      chunks = results.map do |result|
        lines = quiet ? [] : ["== #{result['query']}"]
        result["links"].each { |link| lines << link }
        lines.join("\n")
      end
      chunks.reject(&:empty?).join("\n")
    end

    def links(links)
      links.join("\n")
    end
  end
end
