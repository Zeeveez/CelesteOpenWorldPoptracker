require("scripts/logic/video_links")

active_links = {}

function ExplainReset()
    for i = 0,19 do 
        local explain_obj = Tracker:FindObjectForCode('explain_'..i)
        explain_obj.Icon = "images/icons/collectables/empty.png"
        explain_obj:SetOverlayAlign("left")
        if i == 0 then
            explain_obj.BadgeText = "         ".."No explanation loaded"
        else
            explain_obj.BadgeText = "         "..""
        end
        active_links['explain_'..i] = nil
    end
    local playlist_obj = Tracker:FindObjectForCode('explain_playlist')
    playlist_obj.Icon = "images/icons/collectables/empty.png"
    playlist_obj:SetOverlayAlign("left")
    active_links['explain_playlist'] = nil
end
ExplainReset()

function ExplainLinkClick(code)
    local explain_obj = Tracker:FindObjectForCode(code)
    if not explain_obj.Active then return end
    explain_obj.Active = false
    if active_links[code] then
        explain_obj.Icon = "images/icons/video.png"
        Tracker:OpenLink(active_links[code], "")
    end
end
for i = 0,19 do
    ScriptHost:AddWatchForCode('ExplainLinkClick_'..i, 'explain_'..i, ExplainLinkClick)
end
ScriptHost:AddWatchForCode('ExplainLinkClick_explain_playlist', 'explain_playlist', ExplainLinkClick)

function MakeExplainItem(location)
	local explain_item_code = "explain-"..location:sub(2, -2):gsub(" ", "-"):gsub("?", "-"):lower()

	local function OnLeftClickFunc(self)
        local section = Tracker:FindObjectForCode(location)
        ExplainReset()
        if section.AccessibilityLevel == 0 then 
            Tracker:FindObjectForCode('explain_playlist').BadgeText = "         ".."Location not logically accessible"
            Tracker:UiHint("ActivateTab", "Explanation")
            return
        end

        if not previous_locations then
            Tracker:FindObjectForCode('explain_playlist').BadgeText = "         ".."Location access cache not populated"
            Tracker:UiHint("ActivateTab", "Explanation")
            return
        end
    
        local location = string.sub(section.FullID, 1, #section.FullID - 1)

        local next_room = nil
        local room = location
        local explain_id = 19
        local explain_playlist_links = ''
        while room ~= nil do
            next_room = room
            room = previous_locations[room]
        
            if room then
                local next_room_no = next_room:match('.* Room ([%d%a-]*).*')
                local room_no = room:match('.* Room ([%d%a-]*).*')
                local next_room_label = next_room:match('.* - (.*)')
                if next_room_label == nil then next_room_label = next_room end
                local room_label = room:match('.* - (.*)')
                if room_label == nil then room_label = room end
            
                if next_room_no == room_no or next_room_no == nil or room_no == nil then
                    local video_link = nil
                    if VIDEO_LINKS[room] and VIDEO_LINKS[room][next_room] then
                        for _, current_link in ipairs(VIDEO_LINKS[room][next_room]) do
                            local good = true
                            for _, item_code in ipairs(current_link[2]) do
                                if Tracker:ProviderCountForCode(item_code) == 0 then
                                    good = false
                                    break
                                end
                            end
                            if good then
                                video_link = current_link[3]
                                break
                            end
                        end
                    end
                    if explain_id >= 0 then
                        local explain_obj = Tracker:FindObjectForCode('explain_'..explain_id)
                        if video_link then
                            explain_obj.Icon = "images/icons/video.png"
                            active_links['explain_'..explain_id] = video_link
                        end
                        explain_obj.BadgeText = "         "..room_label.." -> "..next_room_label
                        explain_id = explain_id - 1
                    end
                    if video_link then
                        explain_playlist_links = video_link:match('%?v=(.*)')..','..explain_playlist_links
                    end
                end
            end
        end
    
        if explain_id > 0 then
            for i = (explain_id + 1),19 do
                local new_explain_obj = Tracker:FindObjectForCode('explain_'..(i - explain_id - 1))
                local old_explain_obj = Tracker:FindObjectForCode('explain_'..i)
                new_explain_obj.Icon = old_explain_obj.Icon
                new_explain_obj.BadgeText = old_explain_obj.BadgeText
                old_explain_obj.Icon = "images/icons/collectables/empty.png"
                old_explain_obj.BadgeText = ""
                active_links['explain_'..(i - explain_id - 1)] = active_links['explain_'..i]
                active_links['explain_'..i] = nil
            end
        end
    
        local playlist_obj = Tracker:FindObjectForCode('explain_playlist')
        if #explain_playlist_links ~= 0 then
            playlist_obj.Icon = "images/icons/video.png"
            playlist_obj.BadgeText = "         "..'Playlist (Note: because each link requires a subset of available items, some rooms may have alternate routes to those shown)'
            active_links['explain_playlist'] = 'https://www.youtube.com/watch_videos?video_ids='..string.sub(explain_playlist_links, 1, #explain_playlist_links - 1)
        else
            playlist_obj.Icon = "images/icons/collectables/empty.png"
            playlist_obj.BadgeText = ""
            active_links['explain_playlist'] = nil
        end
    
        Tracker:UiHint("ActivateTab", "Explanation")
    end
	local function OnRightClickFunc(self)
        print("CLICKY2")
    end
	local function ProvidesCodeFunc(self, code)
        if code == explain_item_code then return 1 else return 0 end
    end
	
    local self = ScriptHost:CreateLuaItem()
	self.OnLeftClickFunc = OnLeftClickFunc
	self.OnRightClickFunc = OnRightClickFunc
	self.PotentialCodes = { explain_item_code }
	self.ProvidesCodeFunc = ProvidesCodeFunc
	self.Icon = "images/icons/explain.png"
	return self
end

EXPLAIN_ITEMS = {}
for i,location in pairs(LOCATION_MAPPING) do
	EXPLAIN_ITEMS[location] = MakeExplainItem(location)
end