#!/usr/bin/env bash
set -euo pipefail

repository_dir="$(cd "$(dirname "$0")/.." && pwd)"
consumer_dir="$(mktemp -d)"
trap 'rm -rf "$consumer_dir"' EXIT

# The repository is the exact candidate being tested, not another installed copy.
cat > "$consumer_dir/shard.yml" <<EOF
name: request_validation_consumer
version: 0.0.0
dependencies:
  request_validation:
    path: '$repository_dir'
EOF
cat > "$consumer_dir/main.cr" <<'CRYSTAL'
require "request_validation"

class ConsumerContract < RequestValidation::Contract
  schema do
    required :age, Int32, gteq: 18
  end
end

raise "Installed contract failed" unless ConsumerContract.new.from_params({"age" => "20"}).value!.age == 20
raise "Invalid input was accepted" unless ConsumerContract.new.from_json(%({"age":17})).failure?
puts "Installed request_validation #{RequestValidation::VERSION} verified"
CRYSTAL
cd "$consumer_dir"
shards install
crystal run main.cr
