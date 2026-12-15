--!strict
-- Fishing regions. MVP has only the oil lake; future regions (CLAUDE.md §5.1) go here.

export type Region = {
	Id: string,
	DisplayName: string,
	Order: number,
}

local list: { Region } = {
	{ Id = "OilLake", DisplayName = "Oil Lake", Order = 1 },
}

local byId: { [string]: Region } = {}
for _, r in list do
	byId[r.Id] = r
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
	StartingRegion = "OilLake",
})
