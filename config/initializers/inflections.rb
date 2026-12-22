# Keeps these readable when names are humanized for display.
ActiveSupport::Inflector.inflections(:en) do |inflect|
  %w[BEC RMM OAuth LOLBin].each { |acronym| inflect.acronym acronym }
end
