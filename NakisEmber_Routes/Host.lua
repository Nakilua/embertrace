-- Embertrace Routes (loaded by NakisEmber/RouteLoad.lua): the guide files below are written for the main
-- addon's own table. This folder has a table of its own, so it hands everything on to the main one.
local _, ns = ...
local host = _G.EmbertraceRoutesHost
if host and ns ~= host then setmetatable(ns, { __index = host, __newindex = host }) end
