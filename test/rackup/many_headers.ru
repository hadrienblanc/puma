# frozen_string_literal: true

# Rack app that returns many custom response headers.
# Used by benchmarks/local/str_headers_wrk.sh

HEADER_COUNT = Integer(ENV.fetch("PUMA_BENCH_HEADER_COUNT", 20))

headers = HEADER_COUNT.times.to_h do |i|
  ["X-Custom-Header-#{i}", "value-#{i}"]
end
headers["Content-Type"] = "text/plain"

run ->(_env) { [200, headers, ["OK"]] }
