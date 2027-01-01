-- Shelf.lua: the shelf over the fire. What the guild gets done together leaves a trophy there: only for looks, nobody has to
-- do anything for it, and nothing on it is ever lost. Every copy counts the errands it saw being paid (Board.lua), once each.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local B = U.board
local H = {}
U.shelf = H
-- { its picture, how many, of what, its name, what it is for }: from left to right on the shelf, never taken away again
H.ALL = {
	{ "bell", 1, "errands", "A brass bell", "The first errand anybody did for this guild." },
	{ "arrow", 1, "hunts", "A bent arrow", "The first hunt anybody won for this guild." },
	{ "mug", 10, "errands", "A tankard", "Ten errands done together." },
	{ "silver", 25, "errands", "A silver cup", "Twenty-five errands done together." },
	{ "helm", 5, "hunts", "A horned helm", "Five hunts won." },
	{ "gold", 50, "errands", "A golden cup", "Fifty errands done together." },
	{ "axes", 20, "hunts", "Two crossed axes", "Twenty hunts won." },
	{ "egg", 100, "errands", "A dragon's egg", "A hundred errands. Nobody knows who brought it." },
}
local function book()                -- { errands = n, hunts = n, up = { [picture] = { when, who did it, for whom } } }, saved with the board
	local db = B.saved()
	if not db then return nil end
	if type(db.shelf) ~= "table" then db.shelf = {} end
	local s = db.shelf
	s.errands, s.hunts = tonumber(s.errands) or 0, tonumber(s.hunts) or 0
	if type(s.up) ~= "table" then s.up = {} end
	if type(db.won) ~= "table" then db.won = {} end      -- [id] = true: counted already, while the note is kept
	return s, db.won
end
function H.count()
	local s, won = book()
	if not s then return end
	local new
	for _, id in ipairs(B.ids()) do
		local st, e, who = B.state(id)
		if st == "paid" and not won[id] then
			won[id] = true
			local of = e.kind == "k" and "hunts" or "errands"
			s[of] = s[of] + 1
			for _, t in ipairs(H.ALL) do if t[3] == of and s[of] >= t[2] and not s.up[t[1]] then s.up[t[1]] = { B.now(), who, e.who } new = t end end
		end
	end
	if new and H.news then H.news(new) end      -- (Track.lua says it, once)
end
-- What stands there: { { key, name, line, who = "Corin for Mira", at }, ... }, and what comes next in words
function H.up()
	local s, out, soon = book(), {}, nil
	if not s then return out end
	for _, t in ipairs(H.ALL) do
		local u = s.up[t[1]]
		if u then out[#out + 1] = { key = t[1], name = t[4], line = t[5], at = u[1], who = u[2] and u[3] and U.people.short(u[2]) .. " for " .. U.people.short(u[3]) or nil }
		elseif not soon and t[3] == "errands" then soon = t end
	end
	return out, soon and ("%d done. The next trophy comes at %d."):format(s.errands, soon[2]) or nil
end
function H.line()                    -- over the list of what is done
	local s = book()
	if not s or s.errands + s.hunts == 0 then return nil end
	local e, k = s.errands == 1 and "1 errand" or s.errands .. " errands", s.hunts == 1 and "1 hunt" or s.hunts .. " hunts"
	local soon
	for _, t in ipairs(H.ALL) do if not s.up[t[1]] and t[3] == "errands" then soon = t[2] break end end
	return (s.hunts == 0 and e or s.errands == 0 and k or e .. " and " .. k) .. " together." .. (soon and (" The next trophy comes at %d."):format(soon) or "")
end
