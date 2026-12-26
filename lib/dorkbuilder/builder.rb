module Dorkbuilder
  module Builder
    DOMAIN_TOKEN = "{DOMAIN}".freeze
    DOMAIN_PATTERN = Regexp.new(Regexp.escape(DOMAIN_TOKEN))

    module_function

    def expand(template, domain: nil, vars: {})
      result = template.dup
      unless domain.nil?
        result.gsub!(DOMAIN_PATTERN) { domain.to_s }
      end
      vars.each do |key, value|
        result.gsub!(var_pattern(key)) { value.to_s }
      end
      result
    end

    def var_pattern(key)
      Regexp.new(Regexp.escape("{#{key}}"))
    end

    def profile(profile_name, domain)
      definition = Profiles.fetch(profile_name)
      definition[:templates].map { |template| expand(template, domain: domain) }
    end

    def raw(template, vars: {})
      expand(template, vars: vars)
    end
  end
end
