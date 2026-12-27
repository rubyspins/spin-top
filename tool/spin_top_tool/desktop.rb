# frozen_string_literal: true

require "shellwords"
require_relative "target"

module SpinTopTool
  # A program for this computer, with its SDL3.
  class Desktop < Target
    def output = File.join(directory, name)

    def build
      native = compile_native(ENV.fetch("CC", "cc"), "-O2", *sdl("--cflags"))
      @spinel.compile(@program, output, [*native, *sdl("--libs"), *opengl])
      output
    end

    private

    def sdl(kind) = Shell.read("pkg-config", kind, "sdl3").shellsplit
    def opengl = RUBY_PLATFORM.include?("darwin") ? ["-framework", "OpenGL"] : ["-lGLESv2"]
  end
end
