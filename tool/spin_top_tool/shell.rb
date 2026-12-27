# frozen_string_literal: true

require "open3"
require_relative "error"

module SpinTopTool
  # Runs commands, and raises with their output when one fails.
  module Shell
    module_function

    def run(*command, env: {})
      output, status = Open3.capture2e(env, *command)
      return output if status.success?

      raise Error, "#{command.first(4).join(" ")} ... failed:\n#{output.lines.last(40).join}"
    rescue Errno::ENOENT
      raise Error, "No #{command.first} on PATH"
    end

    # Like run, but answers only the standard output: warnings are not a part of it.
    def read(*command)
      output, errors, status = Open3.capture3(*command)
      return output if status.success?

      raise Error, "#{command.first(4).join(" ")} ... failed:\n#{(output + errors).lines.last(40).join}"
    rescue Errno::ENOENT
      raise Error, "No #{command.first} on PATH"
    end

    # Runs the block for each item, a few at a time, and answers the results in order.
    def parallel(items, workers: 6)
      queue = Queue.new
      items.each_with_index { |item, index| queue << [item, index] }
      queue.close
      results = Array.new(items.length)
      threads = Array.new([workers, items.length].min) do
        Thread.new do
          Thread.current.report_on_exception = false
          while (item, index = queue.pop)
            results[index] = yield item
          end
        end
      end
      threads.each(&:join)
      results
    end
  end
end
