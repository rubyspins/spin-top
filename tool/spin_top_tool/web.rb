# frozen_string_literal: true

require_relative "target"

module SpinTopTool
  # A web page, with Emscripten's own SDL3.
  class Web < Target
    SDL = "-sUSE_SDL=3"

    def output = File.join(directory, "index.html")

    def build
      unless File.file?(File.join(@spinel.root, "lib/wasm32-emscripten/libspinel_rt.a"))
        raise Error, "Spinel has no web runtime: run `make emscripten-rt` in #{@spinel.root}"
      end

      native = compile_native("emcc", "-O2", SDL)
      @spinel.compile(@program, output, [*native, SDL, "-sMIN_WEBGL_VERSION=2", "-sMAX_WEBGL_VERSION=2",
                                         "--shell-file", File.join(ROOT, "web/shell.html")],
                      "--target=wasm32-emscripten")
      title
      FileUtils.rm_rf(objects)
      output
    end

    private

    def title
      page = File.read(output)
      File.write(output, page.sub("<title></title>", "<title>#{name.capitalize}</title>"))
    end
  end
end
