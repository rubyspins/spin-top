# frozen_string_literal: true

require "digest"
require_relative "shell"

module SpinTopTool
  # SDL3 built from its source, for phones: nothing installs it for them. Each source has a folder of its own in the directory.
  class Sdl
    attr_reader :source, :directory

    def initialize(directory, source: ENV["SDL3_SOURCE"])
      raise Error, "Set SDL3_SOURCE to the source of SDL3, from https://github.com/libsdl-org/SDL/releases" unless source
      raise Error, "No SDL3 source in #{source}" unless File.file?(File.join(source, "include/SDL3/SDL.h"))

      @source = File.expand_path(source)
      @directory = File.join(directory, "sdl-#{Digest::SHA256.hexdigest(@source)[0, 8]}")
    end

    def include = File.join(source, "include")

    # Builds a library of this file name, once, and answers where it is.
    def library(file, *options)
      path = File.join(@directory, file)
      return path if File.file?(path)

      Shell.run("cmake", "-S", source, "-B", @directory, "-DCMAKE_BUILD_TYPE=Release", "-DSDL_TEST_LIBRARY=OFF",
                "-DSDL_SHARED=#{file.end_with?(".so") ? "ON" : "OFF"}", "-DSDL_STATIC=#{file.end_with?(".a") ? "ON" : "OFF"}", *options)
      Shell.run("cmake", "--build", @directory, "--parallel", "6")
      path
    end
  end
end
