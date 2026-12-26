require "minitest/autorun"
Dir[File.join(__dir__, "*test.rb")].sort.each { |file| require_relative file }
