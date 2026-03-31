# BenchGecko Lua SDK

Official Lua client for the [BenchGecko](https://benchgecko.ai) API. Query AI model data, benchmark scores, and run side-by-side comparisons from Lua applications.

BenchGecko tracks every major AI model, benchmark, and provider. This rock wraps the public REST API using LuaSocket and LuaSec for HTTPS support, with lua-cjson for JSON parsing.

## Installation

```bash
luarocks install benchgecko
```

Requires Lua 5.1+ with luasocket, luasec, and lua-cjson.

## Quick Start

```lua
local bg = require("benchgecko")

local client = bg.new()

-- List all tracked AI models
local models, err = client:models()
if models then
    print("Tracking " .. #models .. " models")
end

-- List all benchmarks
local benchmarks, err = client:benchmarks()
if benchmarks then
    for i = 1, math.min(5, #benchmarks) do
        print(benchmarks[i].name)
    end
end

-- Compare two models head-to-head
local result, err = client:compare({"gpt-4o", "claude-opus-4"})
if result then
    for _, m in ipairs(result.models) do
        print(m.name)
    end
end
```

## API Reference

### `bg.new(opts)`

Create a new BenchGecko client.

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `base_url` | string | `https://benchgecko.ai` | API base URL |
| `timeout` | number | `30` | HTTP timeout in seconds |

### `client:models()`

Fetch all AI models tracked by BenchGecko. Returns an array of model tables, or `nil` plus an error message on failure.

### `client:benchmarks()`

Fetch all benchmarks tracked by BenchGecko. Returns an array of benchmark tables with name, category, and description.

### `client:compare(model_slugs)`

Compare two or more models side by side. Pass an array of model slug strings (minimum 2). Returns a comparison table with per-model data.

## Error Handling

All methods return two values: the result and an error string. On success, the error is nil. On failure, the result is nil:

```lua
local models, err = client:models()
if err then
    print("Error: " .. err)
else
    print("Got " .. #models .. " models")
end
```

## Data Attribution

Data provided by [BenchGecko](https://benchgecko.ai). Model benchmark scores are sourced from official evaluation suites. Pricing data is updated daily from provider APIs.

## Links

- [BenchGecko](https://benchgecko.ai) - AI model benchmarks, pricing, and rankings
- [API Documentation](https://benchgecko.ai/api-docs)
- [GitHub Repository](https://github.com/BenchGecko/benchgecko-lua)

## License

MIT
