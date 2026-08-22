# frozen_string_literal: true

# Micro-benchmark for Puma::Response#str_headers header processing.
#
# Usage:
#   bundle exec ruby benchmarks/local/str_headers_bench.rb
#
# Compares iterations/sec and object allocations for responses with
# varying numbers of custom headers.

require "benchmark"
require "puma/io_buffer"
require "puma/response"

class StrHeadersBench
  include Puma::Response
  include Puma::Const

  def initialize
    @queue_requests = true
  end

  def run(header_count:, iterations: 100_000)
    env = {
      SERVER_PROTOCOL => HTTP_11,
      REQUEST_METHOD => "GET",
      HTTP_CONNECTION => KEEP_ALIVE
    }

    headers = {}
    header_count.times do |i|
      headers["X-Custom-Header-#{i}"] = "value-#{i}"
    end

    io_buffer = Puma::IOBuffer.new

    GC.start
    before_alloc = GC.stat(:total_allocated_objects)

    elapsed = Benchmark.realtime do
      iterations.times do
        io_buffer.reset
        send(:str_headers, env, 200, headers, [""], io_buffer, true)
      end
    end

    after_alloc = GC.stat(:total_allocated_objects)
    allocations = after_alloc - before_alloc

    {
      header_count: header_count,
      iterations: iterations,
      elapsed: elapsed,
      ips: iterations / elapsed,
      allocations: allocations,
      allocations_per_iter: allocations.to_f / iterations
    }
  end
end

bench = StrHeadersBench.new

puts "Ruby #{RUBY_VERSION} (#{RUBY_ENGINE})"
puts "Puma #{Puma::Const::PUMA_VERSION}"
puts
printf "%-8s %12s %14s %18s\n", "Headers", "iterations/s", "total allocs", "allocs/iter"
puts "-" * 56

[5, 10, 20, 50].each do |count|
  result = bench.run(header_count: count, iterations: 50_000)
  printf "%-8d %12.0f %14d %18.1f\n",
    result[:header_count],
    result[:ips],
    result[:allocations],
    result[:allocations_per_iter]
end
