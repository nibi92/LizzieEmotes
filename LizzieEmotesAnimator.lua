local TWITCHEMOTES_TimeSinceLastUpdate = 0
local TWITCHEMOTES_T = 0;
local issecretvalue = issecretvalue or function()
	return false
end

local function CanReadTable(t)
	return not issecretvalue(t) and t and (not canaccesstable or canaccesstable(t))
end

local function UpdateChatAnimations(frame)
	if not frame or not frame:IsShown() then return end
	local lines = frame.visibleLines
	-- Battlegrounds can restrict the entire list before we can check individual messages.
	if CanReadTable(lines) then
		for _, line in ipairs(lines) do
			if CanReadTable(line) and not issecretvalue(line.messageInfo)
				and line.messageInfo ~= TwitchEmotes_HoverMessageInfo then
				TwitchEmotesAnimator_UpdateEmoteInFontString(line, 28, 28)
			end
		end
	elseif not issecretvalue(lines) and not lines then
		-- EllesmereUI uses a bare ScrollingMessageFrame instead of Blizzard's
		-- chat mixin. Its displayed FontStrings are regions, without visibleLines.
		for _, region in ipairs({frame:GetRegions()}) do
			if region:IsObjectType("FontString") and region:IsShown() then
				TwitchEmotesAnimator_UpdateEmoteInFontString(region, 28, 28)
			end
		end
	end
end

function TwitchEmotesAnimator_OnUpdate(self, elapsed)

	if (TWITCHEMOTES_TimeSinceLastUpdate >= 0.033) then
		if Emoticons_AnimateGuildMOTD then Emoticons_AnimateGuildMOTD() end
		-- Update animated emotes in chat windows
		if CanReadTable(CHAT_FRAMES) then
			for _, frameName in pairs(CHAT_FRAMES) do
				UpdateChatAnimations(_G[frameName])
			end
		end

		-- Resolve on each tick so addon load order and newly opened windows work.
		local modules = EllesmereUI and EllesmereUI._ModuleNS
		local chat = modules and modules.EllesmereUIChat
		local windows = chat and chat._chatWins
		if CanReadTable(windows) then
			for _, window in pairs(windows) do
				UpdateChatAnimations(window.smf)
			end
		end

		-- Update animated emotes in suggestion list
		if (EditBoxAutoCompleteBox and EditBoxAutoCompleteBox:IsShown() and
			EditBoxAutoCompleteBox.existingButtonCount ~= nil) then
			for i = 1, EditBoxAutoCompleteBox.existingButtonCount do
				local cBtn = EditBoxAutoComplete_GetAutoCompleteButton(i);
				if (cBtn:IsVisible()) then
					TwitchEmotesAnimator_UpdateEmoteInFontString(cBtn, 16, 16);
				else
					break
				end
			end
		end

		-- Update animated emotes in statistics screen
		if(TwitchStatsScreen:IsVisible()) then
		   
			local topSentImagePath = TwitchEmotes_defaultpack[TwitchEmoteSentStatKeys[1]] or "Interface\\AddOns\\LizzieEmotes\\Emotes\\1337.tga";
			local animdata = TwitchEmotes_animation_metadata[topSentImagePath:match("(Interface\\AddOns\\LizzieEmotes\\Emotes.-.tga)")]
			
			if(animdata ~= nil) then
				local cFrame = TwitchEmotes_GetCurrentFrameNum(animdata)
				TwitchStatsScreen.topSentEmoteTexture:SetTexCoord(TwitchEmotes_GetTexCoordsForFrame(animdata, cFrame)) 
			end
				

			local topSeenImagePath = TwitchEmotes_defaultpack[TwitchEmoteRecievedStatKeys[1]] or "Interface\\AddOns\\LizzieEmotes\\Emotes\\1337.tga";
			local animdata = TwitchEmotes_animation_metadata[topSeenImagePath:match("(Interface\\AddOns\\LizzieEmotes\\Emotes.-.tga)")]
			if(animdata ~= nil) then
				local cFrame = TwitchEmotes_GetCurrentFrameNum(animdata)
				TwitchStatsScreen.topSeenEmoteTexture:SetTexCoord(TwitchEmotes_GetTexCoordsForFrame(animdata, cFrame)) 
			end
			

			for line=1, 17 do
				local sentEntry = getglobal("TwitchStatsSentEntry"..line)
				local recievedEntry = getglobal("TwitchStatsRecievedEntry"..line)

				if(sentEntry:IsVisible()) then
					TwitchEmotesAnimator_UpdateEmoteInFontString(sentEntry, 16, 16);
				end

				if(recievedEntry:IsVisible()) then
					TwitchEmotesAnimator_UpdateEmoteInFontString(recievedEntry, 16, 16);
				end
			end
		end
		

		TWITCHEMOTES_TimeSinceLastUpdate = 0;
	end

	TWITCHEMOTES_T = TWITCHEMOTES_T + elapsed
	TWITCHEMOTES_TimeSinceLastUpdate = TWITCHEMOTES_TimeSinceLastUpdate +
										elapsed;
end

local function escpattern(x)
	return (
			--x:gsub('%%', '%%%%')
			 --:gsub('^%^', '%%^')
			 --:gsub('%$$', '%%$')
			 --:gsub('%(', '%%(')
			 --:gsub('%)', '%%)')
			 --:gsub('%.', '%%.')
			 --:gsub('%[', '%%[')
			 --:gsub('%]', '%%]')
			 --:gsub('%*', '%%*')
			 x:gsub('%+', '%%+')
			 :gsub('%-', '%%-')
			 --:gsub('%?', '%%?'))
			)
end

-- This will update the texture escapesequence of an animated emote
-- if it exsists in the contents of the fontstring
function TwitchEmotesAnimator_UpdateEmoteInFontString(fontstring, widthOverride, heightOverride)
	local txt = fontstring:GetText();
	if issecretvalue(txt) == true then -- ? Allow non-secret emotes to continue to animate
		return
	end
	if (txt ~= nil) then
		for emoteTextureString in txt:gmatch("(|TInterface\\AddOns\\LizzieEmotes\\Emotes.-|t)") do
			local imagepath = emoteTextureString:match("|T(Interface\\AddOns\\LizzieEmotes\\Emotes.-.tga).-|t")

			local animdata = TwitchEmotes_animation_metadata[imagepath];
			if (animdata ~= nil) then
				local framenum = TwitchEmotes_GetCurrentFrameNum(animdata);
				local nTxt;
				if(widthOverride ~= nil or heightOverride ~= nil) then
					nTxt = txt:gsub(escpattern(emoteTextureString),
										TwitchEmotes_BuildEmoteFrameStringWithDimensions(
										imagepath, animdata, framenum, widthOverride, heightOverride))
				else
					nTxt = txt:gsub(escpattern(emoteTextureString),
									  TwitchEmotes_BuildEmoteFrameString(
										imagepath, animdata, framenum))
				end

				-- If we're updating a chat message we need to alter the messageInfo as wel
				if (fontstring.messageInfo ~= nil) then
					fontstring.messageInfo.message = nTxt
				end
				fontstring:SetText(nTxt);
				txt = nTxt;
			end
		end
	end
end

function TwitchEmotes_GetAnimData(imagepath)
	return TwitchEmotes_animation_metadata[imagepath]
end

function TwitchEmotes_GetCurrentFrameNum(animdata)
	if(animdata.pingpong) then
		local vframen = math.floor((TWITCHEMOTES_T * animdata.framerate) % ((animdata.nFrames * 2) - 1));
		if vframen > animdata.nFrames then
			vframen = animdata.nFrames - (vframen % animdata.nFrames)
		end
		return  vframen
	end
	
	return math.floor((TWITCHEMOTES_T * animdata.framerate) % animdata.nFrames);
end

function TwitchEmotes_GetTexCoordsForFrame(animdata, framenum)
	local fHeight = animdata.frameHeight;
	return 0, 1 ,framenum * fHeight / animdata.imageHeight, ((framenum * fHeight) + fHeight) / animdata.imageHeight
end

function TwitchEmotes_BuildEmoteFrameString(imagepath, animdata, framenum)
	local top = framenum * animdata.frameHeight;
	local bottom = top + animdata.frameHeight;

	local emoteStr = "|T" .. imagepath .. ":" .. animdata.frameWidth .. ":" ..
						animdata.frameHeight .. ":0:0:" .. animdata.imageWidth ..
						":" .. animdata.imageHeight .. ":0:" ..
						animdata.frameWidth .. ":" .. top .. ":" .. bottom ..
						"|t";
	return emoteStr
end

function TwitchEmotes_BuildEmoteFrameStringWithDimensions(imagepath, animdata,
														framenum, framewidth,
														frameheight)
	local top = framenum * animdata.frameHeight;
	local bottom = top + animdata.frameHeight;

	local emoteStr = "|T" .. imagepath .. ":" .. framewidth .. ":" ..
						frameheight .. ":0:0:" .. animdata.imageWidth .. ":" ..
						animdata.imageHeight .. ":0:" .. animdata.frameWidth ..
						":" .. top .. ":" .. bottom .. "|t";
	return emoteStr
end
