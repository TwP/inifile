# coding: utf-8
lib = File.expand_path('../lib', __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'inifile'

Gem::Specification.new do |spec|
  spec.name          = "inifile"
  spec.version       = IniFile::VERSION
  spec.authors       = ["Tim Pease"]
  spec.email         = ["tim.pease@gmail.com"]
  spec.summary       = %q{INI file reader and writer with environment variable and section references}
  spec.description   = %q{IniFile is a pure ruby gem that can read and write most INI file formats. Values can refer to environment variables with ENV['NAME'] and to earlier values of the same file with ${SECTION:NAME} or ${NAME}.}
  spec.homepage      = "https://rubygems.org/gems/inifile"
  spec.license       = "MIT"

  spec.required_ruby_version = ">= 1.9.3"

  spec.files         = `git ls-files -z`.split("\x0")
  spec.executables   = spec.files.grep(%r{^bin/}) { |f| File.basename(f) }
  spec.test_files    = spec.files.grep(%r{^(test|spec|features)/})
  spec.require_paths = ["lib"]

  spec.add_development_dependency "bones",      "~> 3.8"
  spec.add_development_dependency "bones-git",  "~> 1.3"
end
