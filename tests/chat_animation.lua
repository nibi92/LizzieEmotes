-- Run from the repository root with Lua 5.1+.
local blocked = {}
local originalPairs, originalIpairs = pairs, ipairs
function pairs(t)
	assert(not blocked[t], "iterated restricted table")
	return originalPairs(t)
end
function ipairs(t)
	assert(not blocked[t], "iterated restricted list")
	return originalIpairs(t)
end
function canaccesstable(t) return not blocked[t] end

local function shown() return true end
local function line() return {messageInfo = {}} end
local first, second = line(), line()
CHAT_FRAMES = {"ChatFrame1", "ChatFrame2"}
ChatFrame1 = {IsShown = shown, visibleLines = {first}}
ChatFrame2 = {IsShown = shown, visibleLines = {second}}
TwitchStatsScreen = {IsVisible = function() return false end}
local windows = {}
EllesmereUI = {_ModuleNS = {EllesmereUIChat = {_chatWins = windows}}}

dofile("LizzieEmotesAnimator.lua")
local updates = {}
function TwitchEmotesAnimator_UpdateEmoteInFontString(target)
	updates[target] = (updates[target] or 0) + 1
end
local function tick() TwitchEmotesAnimator_OnUpdate(nil, 0.04) end
tick() -- Prime the animation timer.
blocked[ChatFrame1.visibleLines], blocked[windows] = true, true
tick()
tick()
assert(not updates[first] and updates[second] == 2)
blocked[CHAT_FRAMES] = true
tick()
assert(updates[second] == 2)
blocked = {}
tick()
assert(updates[first] == 1 and updates[second] == 3)
canaccesstable = nil -- Older clients.
TwitchEmotes_HoverMessageInfo = second.messageInfo
tick()
assert(updates[first] == 2 and updates[second] == 3)
