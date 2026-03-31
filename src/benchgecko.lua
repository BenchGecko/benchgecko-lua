--- BenchGecko - Lua SDK for AI model benchmark comparison and cost estimation.
-- Built on data from https://benchgecko.ai
-- @module benchgecko
-- @license MIT

local benchgecko = {}
benchgecko._VERSION = "0.1.0"

--- All benchmark categories tracked by BenchGecko.
benchgecko.categories = {
    "reasoning",
    "coding",
    "knowledge",
    "instruction",
    "multilingual",
    "safety",
    "long_context",
    "vision",
    "agentic"
}

--- Tier thresholds: {minimum_score, tier_name}
local tier_thresholds = {
    {90, "S"},
    {80, "A"},
    {70, "B"},
    {60, "C"},
    {0,  "D"}
}

--- Create a new model table.
-- @param name string Model identifier (e.g., "gpt-4o")
-- @param provider string Provider name (e.g., "OpenAI")
-- @return table A model table ready for use with other functions
function benchgecko.new_model(name, provider)
    return {
        name = name,
        provider = provider,
        context_window = nil,
        scores = {},
        input_price_per_mtok = nil,
        output_price_per_mtok = nil
    }
end

--- Set the context window for a model.
-- @param model table The model table
-- @param tokens number Maximum context window in tokens
-- @return table The model (for chaining)
function benchgecko.set_context_window(model, tokens)
    model.context_window = tokens
    return model
end

--- Add a benchmark score to a model (clamped to 0-100).
-- @param model table The model table
-- @param category string Benchmark category name
-- @param score number Score value (0.0 to 100.0)
-- @return table The model (for chaining)
function benchgecko.add_score(model, category, score)
    model.scores[category] = math.max(0, math.min(100, score))
    return model
end

--- Set pricing for a model in USD per million tokens.
-- @param model table The model table
-- @param input_per_mtok number Input price per million tokens
-- @param output_per_mtok number Output price per million tokens
-- @return table The model (for chaining)
function benchgecko.set_pricing(model, input_per_mtok, output_per_mtok)
    model.input_price_per_mtok = input_per_mtok
    model.output_price_per_mtok = output_per_mtok
    return model
end

--- Count the number of scores a model has.
-- @param model table The model table
-- @return number Number of scored categories
function benchgecko.score_count(model)
    local count = 0
    for _ in pairs(model.scores) do
        count = count + 1
    end
    return count
end

--- Calculate the average benchmark score.
-- @param model table The model table
-- @return number|nil Average score, or nil if no scores
function benchgecko.average_score(model)
    local total, count = 0, 0
    for _, score in pairs(model.scores) do
        total = total + score
        count = count + 1
    end
    if count == 0 then return nil end
    return total / count
end

--- Classify a model into a performance tier.
-- @param model table The model table
-- @return string|nil Tier letter ("S", "A", "B", "C", "D") or nil
function benchgecko.model_tier(model)
    local avg = benchgecko.average_score(model)
    if avg == nil then return nil end
    for _, threshold in ipairs(tier_thresholds) do
        if avg >= threshold[1] then
            return threshold[2]
        end
    end
    return "D"
end

--- Get the tier description.
-- @param tier string Tier letter
-- @return string Human-readable tier description
function benchgecko.tier_description(tier)
    local descriptions = {
        S = "Elite frontier models (90+)",
        A = "Strong general-purpose models (80-89)",
        B = "Capable mid-range models (70-79)",
        C = "Budget or older generation (60-69)",
        D = "Entry-level or legacy (<60)"
    }
    return descriptions[tier] or "Unknown"
end

--- Compute value score: average performance per dollar of blended token price.
-- @param model table The model table
-- @return number|nil Value score, or nil if pricing or scores missing
function benchgecko.value_score(model)
    local avg = benchgecko.average_score(model)
    if avg == nil then return nil end
    if model.input_price_per_mtok == nil or model.output_price_per_mtok == nil then
        return nil
    end
    local blended = model.input_price_per_mtok + model.output_price_per_mtok
    if blended <= 0 then return nil end
    return avg / blended
end

--- Check if a model has pricing information.
-- @param model table The model table
-- @return boolean
function benchgecko.has_pricing(model)
    return model.input_price_per_mtok ~= nil and model.output_price_per_mtok ~= nil
end

--- Look up a model by name in a list.
-- @param models table Array of model tables
-- @param name string Model name to find
-- @return table|nil The matching model, or nil
function benchgecko.get_model(models, name)
    for _, model in ipairs(models) do
        if model.name == name then
            return model
        end
    end
    return nil
end

--- Compare two models across mutually-scored benchmark categories.
-- @param model_a table First model
-- @param model_b table Second model
-- @return table Comparison result with deltas, a_wins, b_wins, ties, winner
function benchgecko.compare_models(model_a, model_b)
    local deltas = {}
    local a_wins = {}
    local b_wins = {}
    local ties = {}

    for category, score_a in pairs(model_a.scores) do
        local score_b = model_b.scores[category]
        if score_b ~= nil then
            local delta = score_a - score_b
            deltas[category] = delta
            if math.abs(delta) < 0.001 then
                ties[#ties + 1] = category
            elseif delta > 0 then
                a_wins[#a_wins + 1] = category
            else
                b_wins[#b_wins + 1] = category
            end
        end
    end

    local avg_a = benchgecko.average_score(model_a) or 0
    local avg_b = benchgecko.average_score(model_b) or 0
    local winner = avg_b > avg_a and model_b or model_a

    return {
        model_a = model_a,
        model_b = model_b,
        deltas = deltas,
        a_wins = a_wins,
        b_wins = b_wins,
        ties = ties,
        winner = winner
    }
end

--- Estimate inference cost in USD for a given number of tokens.
-- @param model table The model table
-- @param input_tokens number Number of input tokens
-- @param output_tokens number Number of output tokens
-- @return number|nil Cost in USD, or nil if no pricing
function benchgecko.estimate_cost(model, input_tokens, output_tokens)
    if not benchgecko.has_pricing(model) then return nil end
    local input_cost = (input_tokens / 1000000) * model.input_price_per_mtok
    local output_cost = (output_tokens / 1000000) * model.output_price_per_mtok
    return input_cost + output_cost
end

--- Estimate monthly cost assuming daily request volume.
-- @param model table The model table
-- @param daily_requests number Requests per day
-- @param avg_input_tokens number Average input tokens per request
-- @param avg_output_tokens number Average output tokens per request
-- @return number|nil Monthly cost in USD, or nil if no pricing
function benchgecko.estimate_monthly(model, daily_requests, avg_input_tokens, avg_output_tokens)
    local per_request = benchgecko.estimate_cost(model, avg_input_tokens, avg_output_tokens)
    if per_request == nil then return nil end
    return per_request * daily_requests * 30
end

--- Rank models by score in a specific category (descending).
-- Models without the category are excluded.
-- @param models table Array of model tables
-- @param category string Benchmark category
-- @return table Array of {model=..., score=...} sorted descending
function benchgecko.rank_by_category(models, category)
    local ranked = {}
    for _, model in ipairs(models) do
        local score = model.scores[category]
        if score ~= nil then
            ranked[#ranked + 1] = {model = model, score = score}
        end
    end
    table.sort(ranked, function(a, b) return a.score > b.score end)
    return ranked
end

--- Filter models by performance tier.
-- @param models table Array of model tables
-- @param tier string Tier letter ("S", "A", "B", "C", "D")
-- @return table Array of models matching the tier
function benchgecko.filter_by_tier(models, tier)
    local result = {}
    for _, model in ipairs(models) do
        if benchgecko.model_tier(model) == tier then
            result[#result + 1] = model
        end
    end
    return result
end

--- Find the model with the best value score.
-- @param models table Array of model tables
-- @return table|nil The most cost-effective model, or nil
function benchgecko.best_value(models)
    local best_model = nil
    local best_vs = -1
    for _, model in ipairs(models) do
        local vs = benchgecko.value_score(model)
        if vs ~= nil and vs > best_vs then
            best_vs = vs
            best_model = model
        end
    end
    return best_model
end

--- Generate a human-readable summary string for a model.
-- @param model table The model table
-- @return string Summary line
function benchgecko.model_summary(model)
    local tier = benchgecko.model_tier(model)
    local tier_str = tier and string.format(" [%s-Tier]", tier) or ""
    local avg = benchgecko.average_score(model)
    local avg_str = avg and string.format(" avg=%.1f", avg) or ""
    local vs = benchgecko.value_score(model)
    local val_str = vs and string.format(" value=%.1f", vs) or ""
    return string.format("%s (%s)%s%s%s", model.name, model.provider, tier_str, avg_str, val_str)
end

return benchgecko
