--- BenchGecko - Official Lua SDK for the BenchGecko API.
-- Query AI model data, benchmark scores, and run side-by-side
-- model comparisons programmatically.
--
-- @module benchgecko
-- @usage
--   local bg = require("benchgecko")
--   local client = bg.new()
--   local models = client:models()

local http = require("socket.http")
local ltn12 = require("ltn12")
local cjson = require("cjson")
local https = require("ssl.https")

local benchgecko = {}
benchgecko.__index = benchgecko

local VERSION = "0.1.0"
local DEFAULT_BASE_URL = "https://benchgecko.ai"

--- Create a new BenchGecko client.
-- @param opts table Optional configuration.
-- @param opts.base_url string API base URL (default: https://benchgecko.ai).
-- @param opts.timeout number HTTP timeout in seconds (default: 30).
-- @return table Client instance.
function benchgecko.new(opts)
    opts = opts or {}
    local self = setmetatable({}, benchgecko)
    self.base_url = (opts.base_url or DEFAULT_BASE_URL):gsub("/+$", "")
    self.timeout = opts.timeout or 30
    return self
end

--- Internal: send a GET request to the BenchGecko API.
local function request(self, path, params)
    local url = self.base_url .. path

    if params then
        local parts = {}
        for k, v in pairs(params) do
            parts[#parts + 1] = k .. "=" .. v
        end
        if #parts > 0 then
            url = url .. "?" .. table.concat(parts, "&")
        end
    end

    local response_body = {}
    local use_https = url:sub(1, 5) == "https"
    local requester = use_https and https or http

    local result, status_code, headers = requester.request({
        url = url,
        method = "GET",
        headers = {
            ["User-Agent"] = "benchgecko-lua/" .. VERSION,
            ["Accept"] = "application/json",
        },
        sink = ltn12.sink.table(response_body),
        timeout = self.timeout,
    })

    if not result then
        return nil, "Request failed: " .. tostring(status_code)
    end

    local body = table.concat(response_body)

    if status_code < 200 or status_code >= 300 then
        return nil, string.format("API error (status %d): %s", status_code, body)
    end

    local ok, decoded = pcall(cjson.decode, body)
    if not ok then
        return nil, "Failed to parse JSON response"
    end

    return decoded, nil
end

--- List all AI models tracked by BenchGecko.
-- @return table Array of model objects, or nil + error message.
function benchgecko:models()
    return request(self, "/api/v1/models")
end

--- List all benchmarks tracked by BenchGecko.
-- @return table Array of benchmark objects, or nil + error message.
function benchgecko:benchmarks()
    return request(self, "/api/v1/benchmarks")
end

--- Compare two or more AI models side by side.
-- @param model_slugs table Array of model slug strings (minimum 2).
-- @return table Comparison result, or nil + error message.
function benchgecko:compare(model_slugs)
    if not model_slugs or #model_slugs < 2 then
        return nil, "At least 2 models are required for comparison"
    end
    return request(self, "/api/v1/compare", {
        models = table.concat(model_slugs, ",")
    })
end

return benchgecko
