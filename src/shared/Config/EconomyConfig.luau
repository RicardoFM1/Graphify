--!strict
-- Single currency for the MVP (CLAUDE.md §4.1 "Não criar diversas moedas").

return table.freeze({
	CurrencyName = "Cash",
	StartingCash = 50,
	MaxCash = 1_000_000_000_000, -- hard cap; balances are clamped, never exceed
})
