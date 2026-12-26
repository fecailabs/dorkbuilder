require_relative "dorkbuilder/version"

module Dorkbuilder
  class Error < StandardError; end
  class UsageError < Error; end
  class UnknownProfileError < Error; end
end

require_relative "dorkbuilder/profiles"
require_relative "dorkbuilder/builder"
require_relative "dorkbuilder/parser"
require_relative "dorkbuilder/engine"
require_relative "dorkbuilder/runner"
require_relative "dorkbuilder/output"
require_relative "dorkbuilder/options"
require_relative "dorkbuilder/cli"
