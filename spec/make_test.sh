#!/usr/bin/env bash
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

ln -s /usr/bin/false "$tmp/bundle"
for file in '' spec README.md missing_spec.rb; do
  if PATH="$tmp:$PATH" make test-file FILE="$file" >"$tmp/output" 2>&1; then
    exit 1
  fi
  grep -q 'Usage: make test-file' "$tmp/output"
done

cat >"$tmp/offline_spec.rb" <<'RUBY'
RSpec.describe 'Make offline tests' do
  it 'rejects a missing cassette even when the shell enables recording' do
    expect(VCR.configuration.default_cassette_options[:record]).to eq(:none)
    VCR.use_cassette('missing_make_test') do
      expect { Net::HTTP.get(URI('https://example.invalid/')) }.to raise_error(VCR::Errors::UnhandledHTTPRequestError)
    end
  end
end
RUBY

VCR_MODE=record make test-file FILE="$tmp/offline_spec.rb"
