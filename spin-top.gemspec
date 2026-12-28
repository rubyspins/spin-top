# frozen_string_literal: true

require_relative "lib/spin_top/version"

Gem::Specification.new do |spec|
  spec.name = "spin-top"
  spec.version = SpinTop::VERSION
  spec.authors = ["Ruby Spins"]
  spec.summary = "A toy box for making games in Ruby."
  spec.description = "Write a 2D or low-poly 3D game in Ruby, and compile it with Spinel for the desktop, the web, phones and Nintendo Switch homebrew."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-top"
  spec.metadata = { "changelog_uri" => "https://github.com/rubyspins/spin-top/blob/main/CHANGELOG.md",
                   "source_code_uri" => "https://github.com/rubyspins/spin-top",
                   "rubygems_mfa_required" => "true" }
  spec.required_ruby_version = ">= 3.2"

  # Explicit file list works before the first git commit and ships both require spellings.
  spec.files = [
    "LICENSE",
    "README.md",
    "CHANGELOG.md",
    "exe/spin-top",
    *Dir.glob("{examples,native,tool,web}/**/*.{rb,c,h,html,glb}", base: __dir__).sort,
    "spin.toml",
    "spin-top.rb",
    "spin_top.rb",
    *Dir.glob("lib/**/*.rb", base: __dir__).sort,
    *Dir.glob("sig/**/*.rbs", base: __dir__).sort
  ].uniq
  spec.bindir = "exe"
  spec.executables = ["spin-top"]
  spec.require_paths = ["lib"]
  # rbs -I sig validate checks the signatures in sig/ (bin/verify runs it).
  spec.add_development_dependency "rbs", ">= 3.4", "< 5"
end
