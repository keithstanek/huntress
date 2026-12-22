ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
# Its compile cache deadlocks while loading native extensions on Windows Ruby 4.
require "bootsnap/setup" unless Gem.win_platform?
