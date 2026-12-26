module Dorkbuilder
  class Options
    COMMANDS = %w[profiles build run listlinks].freeze

    attr_reader :command, :profile, :domain, :raw, :vars, :engine, :limit, :outfile, :inputfile

    def initialize
      @command = nil
      @profile = nil
      @domain = nil
      @raw = nil
      @vars = {}
      @engine = nil
      @limit = nil
      @outfile = nil
      @inputfile = nil
      @json = false
      @quiet = false
      @help = false
      @version = false
    end

    def self.parse(argv)
      options = new
      options.parse(argv)
      options
    end

    def parse(argv)
      args = argv.dup
      until args.empty?
        token = args.shift
        apply(token, args)
      end
      validate
    end

    def json?
      @json
    end

    def quiet?
      @quiet
    end

    def help?
      @help
    end

    def version?
      @version
    end

    def apply(token, args)
      if token == "-version"
        @version = true
        return
      end
      name, attached = split_token(token)
      case name
      when "-p", "--profile" then @profile = value_for(args, attached, name)
      when "-d", "--domain" then @domain = value_for(args, attached, name)
      when "--raw" then @raw = value_for(args, attached, name)
      when "--vars" then add_var(value_for(args, attached, name))
      when "--engine" then @engine = value_for(args, attached, name)
      when "-n" then @limit = parse_limit(value_for(args, attached, name))
      when "-o", "--output" then @outfile = value_for(args, attached, name)
      when "-f", "--file" then @inputfile = value_for(args, attached, name)
      when "--json" then @json = true
      when "-q", "--quiet" then @quiet = true
      when "-h", "--help" then @help = true
      when "-" then raise UsageError, "unexpected argument: -"
      else apply_unknown(token)
      end
    end

    def split_token(token)
      if token.start_with?("--")
        index = token.index("=")
        index ? [token[0...index], token[(index + 1)..]] : [token, nil]
      elsif token.start_with?("-") && token.length > 2
        [token[0, 2], token[2..]]
      else
        [token, nil]
      end
    end

    def value_for(args, attached, name)
      return attached unless attached.nil?
      value = args.shift
      raise UsageError, "missing value for #{name}" if value.nil?

      value
    end

    def add_var(entry)
      key, separator, value = entry.partition("=")
      raise UsageError, "invalid --vars entry (expected k=v): #{entry}" if separator.empty? || key.empty?

      @vars[key] = value
    end

    def parse_limit(value)
      raise UsageError, "invalid -n value (expected positive integer): #{value}" unless value =~ /\A[1-9]\d*\z/

      value.to_i
    end

    def apply_unknown(token)
      if token.start_with?("-")
        raise UsageError, "unknown option: #{token}"
      elsif @command.nil?
        @command = token
        raise UsageError, "unknown command: #{token}" unless COMMANDS.include?(token)
      else
        raise UsageError, "unexpected argument: #{token}"
      end
    end

    def validate
      validate_command_selection
      return if @help || @version
      return unless COMMANDS.include?(@command)

      case @command
      when "build", "run" then validate_query_source
      when "listlinks"
        raise UsageError, "-f file is required for listlinks" if @inputfile.nil?
      end
    end

    def validate_command_selection
      if @command.nil? && !@help && !@version
        raise UsageError, "no command given (expected one of: #{COMMANDS.join(', ')})"
      end
    end

    def validate_query_source
      raise UsageError, "cannot combine --raw with -p" if @raw && @profile
      raise UsageError, "either -p PROFILE or --raw TEMPLATE is required" if @raw.nil? && @profile.nil?
      raise UsageError, "-d DOMAIN is required with -p" if @profile && @domain.nil?
    end
  end
end
