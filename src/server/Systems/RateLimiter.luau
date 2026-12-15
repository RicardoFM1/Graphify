--!strict
-- Token bucket per (player, key). `rate` requests per second, bursts up to `burst`.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable({} :: {
	rate: number,
	burst: number,
	buckets: { [any]: { tokens: number, last: number } },
	clock: () -> number,
}, RateLimiter))

function RateLimiter.new(rate: number, burst: number?, clock: (() -> number)?): RateLimiter
	return setmetatable({
		rate = rate,
		burst = burst or math.max(1, rate),
		buckets = {},
		clock = clock or os.clock,
	}, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self.clock()
	local b = self.buckets[key]
	if not b then
		b = { tokens = self.burst, last = now }
		self.buckets[key] = b
	end
	b.tokens = math.min(self.burst, b.tokens + (now - b.last) * self.rate)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self.buckets[key] = nil
end

return RateLimiter
