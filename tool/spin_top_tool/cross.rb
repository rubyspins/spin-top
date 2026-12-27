# frozen_string_literal: true

require "digest"
require "shellwords"
require_relative "build_lines"
require_relative "target"

module SpinTopTool
  # A game for another machine. Spinel writes the C, and that machine's compiler takes it with Spinel's runtime.
  # The runtime is compiled once, and kept until its flags or its sources change.
  #
  # A platform says what its compiler is (cc), its flags, and the rules that link the objects (link).
  class Cross < Target
    def build
      refuse_spaces
      FileUtils.mkdir_p([objects, kept])
      lines = BuildLines.new(Shell.read(@spinel.binary, "--cc=#{compiler}", *@spinel.flags, @program, "--print-build"))
      Shell.run(@spinel.binary, "--cc=#{compiler}", *@spinel.flags, @program, "-c", "--no-line-map", "-o", source)
      File.write(makefile, rules(lines))
      Shell.run(*shell, "make", "-s", "-j6", "-f", makefile)
      output
    end

    private

    # make cannot take them in the name of a file.
    def refuse_spaces
      path = [directory, @program, @spinel.root, ROOT].find { |name| name.include?(" ") }
      raise Error, "This build cannot take a path with a space: #{path}" if path
    end

    def source = File.join(directory, "game.c")
    def makefile = File.join(directory, "Makefile")
    def parent = File.dirname(directory)
    def kept = File.join(parent, "runtime")

    # What goes in front of a command to run it where the compiler is.
    def shell = ["env", "-C", directory]

    # C files of this platform only.
    def extra = []

    # Spinel asks the compiler about its C library, and takes one word for it.
    def compiler
      @compiler ||= File.join(directory, "cc").tap do |path|
        FileUtils.mkdir_p(directory)
        File.write(path, "#!/bin/sh\nexec #{[*shell, *cc].shelljoin} \"$@\"\n")
        File.chmod(0o755, path)
      end
    end

    def runtime = Dir[File.join(@spinel.root, "lib/*.c"), File.join(@spinel.root, "lib/regexp/*.c")].sort

    # Each file of C, and the object made of it.
    def made(lines, words)
      own = [source, *NATIVE.map { |file| File.join(ROOT, "native/#{file}.c") }, *lines.objects.map { |file| file.sub(/\.o\z/, ".c") }, *extra]
      sum = Digest::SHA256.hexdigest([*cc, words, *Dir[File.join(@spinel.root, "lib/**/*.{c,h,inc}")].sort.map { |file| File.binread(file) }].join)
      folder = File.join(kept, sum[0, 16])
      FileUtils.mkdir_p(folder)
      own.to_h { |file| [file, File.join(objects, object(file))] }.merge(runtime.to_h { |file| [file, File.join(folder, object(file))] })
    end

    def object(file) = "#{file.delete_prefix("/").tr("/", "_").delete_suffix(".c")}.o"

    def rules(lines)
      words = [*lines.flags, "-I#{@spinel.root}/lib/regexp/shim", *lines.includes.map { |path| "-I#{path}" }, *flags].shelljoin
      made = made(lines, words)
      <<~MAKE
        .DELETE_ON_ERROR:
        CC = #{cc.shelljoin}
        #{link(made).chomp}
        #{made.map { |file, object| "#{object}: #{file}\n\t$(CC) #{words} -c $< -o $@" }.join("\n")}
        #{NATIVE.map { |file| made.fetch(File.join(ROOT, "native/#{file}.c")) }.join(" ")}: #{Dir[File.join(ROOT, "native/*.h")].join(" ")}
      MAKE
    end
  end
end
