require "yaml"
require "../src/request_validation"

manifest_version = YAML.parse(File.read(File.join(__DIR__, "..", "shard.yml")))["version"].as_s
raise "shard.yml and RequestValidation::VERSION disagree" unless manifest_version == RequestValidation::VERSION
if (ref = ENV["GITHUB_REF"]?) && ref.starts_with?("refs/tags/v")
  raise "Release tag and library version disagree" unless ref == "refs/tags/v#{manifest_version}"
end
puts "Version #{manifest_version} verified"
