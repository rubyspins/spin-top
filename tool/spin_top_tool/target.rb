# frozen_string_literal: true

require "fileutils"
require_relative "spinel"

module SpinTopTool
  # One game built for one platform, in build/spin-top/PLATFORM/GAME.
  class Target
    NATIVE = %w[host render audio].freeze

    attr_reader :name, :directory

    def initialize(program, spinel: Spinel.new, build: File.expand_path("build/spin-top"))
      @program = File.expand_path(program)
      raise Error, "No such program: #{program}" unless File.file?(@program)

      @spinel = spinel
      @name = File.basename(program, ".rb").gsub(/[^A-Za-z0-9_]/, "_")
      @directory = File.join(build, platform, @name)
    end

    private

    def platform = self.class.name.split("::").last.downcase
    def objects = File.join(@directory, "objects")

    # The C of the gem, compiled with these words in front.
    def compile_native(*compiler)
      FileUtils.mkdir_p(objects)
      Shell.parallel(NATIVE) do |file|
        object = File.join(objects, "#{file}.o")
        Shell.run(*compiler, "-c", File.join(ROOT, "native/#{file}.c"), "-o", object)
        object
      end
    end
  end
end
