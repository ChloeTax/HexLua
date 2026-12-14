local SpecialHandlers = {}

local function startsWith(inputstr, check)
    return string.sub(inputstr,1,#check) == check
end

local function roundNumberString(number)
    local s = tostring(math.floor(math.abs(number)*100))
    if 3 - #s > 0 then
        s = string.rep("0", 3 - #s)..s
    end
    local leading = string.sub(s,1,#s-2)
    local trailing = string.sub(s,#s-1)

    if leading == "" then leading = "0" end
    if number < 0 then leading = "-" .. leading end
    return table.concat({leading,".",trailing})
end

-- table.insert(SpecialHandlers,{999,function(iota, castEnv) --debug
--     if castEnv then
--         print("___")
--         print("iota:", iota:display())
--         print("introDepth:", castEnv.data.hexcasting.introDepth.number)
--         print("stack:", castEnv.stack:display())
--         print("introIotas:", castEnv.data.hexcasting.introIotas:display())
--         print("considering:", castEnv.data.hexcasting.considering:display())
--         print("---")
--     end
-- end})


table.insert(SpecialHandlers,{1000,function(_, castEnv) --setup
    if castEnv and not castEnv.data.hexcasting then
        castEnv.data.hexcasting = {
            introDepth = Hexcasting.Iotas.hexcasting.double:new(0),
            introIotas = Hexcasting.Iotas.hexcasting.list:new(),
            ravenmind = Hexcasting.Iotas.hexcasting.null:new(),
            considering = Hexcasting.Iotas.hexcasting.bool:new(false)
        }
    end
end})


table.insert(SpecialHandlers,{500,function(iota, castEnv) -- add considered iota
    if castEnv then
        if castEnv.data.hexcasting.considering.bool then
            local pattern = {}
            pattern.action = function(self, castEnv)
                castEnv.data.hexcasting.considering = Hexcasting.Iotas.hexcasting.bool:new(false)

                if castEnv.data.hexcasting.introDepth.number == 0 then
                    castEnv.stack:push(iota)
                else
                    castEnv.data.hexcasting.introIotas:append(iota)
                end
            end
            return pattern
        end
    end
end})

table.insert(SpecialHandlers,{400,function(iota, castEnv) --Consideration
    if iota.Type == "hexcasting:pattern" and iota.Angles == "qqqaw" then
        local pattern = {}
        pattern.action = function(self, castEnv)
            castEnv.data.hexcasting.considering = Hexcasting.Iotas.hexcasting.bool:new(true)
        end
        pattern.name = "Consideration"
        return pattern
    end
end})




table.insert(SpecialHandlers,{300,function(iota, castEnv) --intro
    if iota.Type == "hexcasting:pattern" and iota.Angles == "qqq" then
        local pattern = {}
        pattern.action = function(self, castEnv)
            if castEnv.data.hexcasting.introDepth.number == 0 then
                castEnv.data.hexcasting.introIotas = Hexcasting.Iotas.hexcasting.list:new()
            else
                castEnv.data.hexcasting.introIotas:append(iota)
            end
            castEnv.data.hexcasting.introDepth.number = castEnv.data.hexcasting.introDepth.number + 1
        end
        pattern.name = "Introspection"
        return pattern
    end
end})

table.insert(SpecialHandlers,{300,function(iota, castEnv) --retro
    if iota.Type == "hexcasting:pattern" and iota.Angles == "eee" then
        local pattern = {}
        pattern.action = function(self, castEnv)
            castEnv.data.hexcasting.introDepth.number = castEnv.data.hexcasting.introDepth.number - 1
            if castEnv.data.hexcasting.introDepth.number == 0 then
                castEnv.stack:push(castEnv.data.hexcasting.introIotas)
                castEnv.data.hexcasting.introIotas = Hexcasting.Iotas.hexcasting.list:new()
            else
                castEnv.data.hexcasting.introIotas:append(iota)
            end
        end
        pattern.name = "Retrospection"
        return pattern
    end
end})


table.insert(SpecialHandlers,{200,function(iota, castEnv) --append iota to list
    if castEnv then
        if castEnv.data.hexcasting.introDepth.number > 0 then
            local pattern = {}
            pattern.action = function(self, castEnv)
                castEnv.data.hexcasting.introIotas:append(iota)
            end
            return pattern
        end
    end
end})


---comment returns the number for a number literal
---@param iota table
---@diagnostic disable-next-line: undefined-doc-name
---@param castEnv castEnv
---@return table | nil
table.insert(SpecialHandlers,{100,function(iota, castEnv)
    if iota.Type ~= "hexcasting:pattern" then return end
    local anglesigs = iota.Angles
    local startDir = iota.Direction

    if startsWith(anglesigs,"aqaa") or startsWith(anglesigs,"dedd") then

        local pattern = {direction = startDir, is_per_world = "False", id = "hexcasting:number"}

        local x = 0

        for i = 5, string.len(anglesigs) do
            local char = string.sub(anglesigs, i, i)
            if     char == "a" then x = x * 2
            elseif char == "q" then x = x + 5
            elseif char == "w" then x = x + 1
            elseif char == "e" then x = x + 10
            elseif char == "d" then x = x / 2
            end
        end

        if startsWith(anglesigs,"dedd") then x = x * -1 end

        pattern.name = "Numerical Reflection: " .. roundNumberString(x)

        pattern.action = function(self, castEnv)
            castEnv.stack:push(Hexcasting.Iotas.hexcasting.double:new(x))
        end

        return pattern
    end

    return nil
end})

table.insert(SpecialHandlers,{100,function(iota, castEnv) --Bookkeeper
    if iota.Type == "hexcasting:pattern" and iota.Angles == "a" then
        local pattern = {}
        pattern.action = function(self, castEnv)
            castEnv.stack:pop()
        end
        pattern.name = "Bookkeeper v (temp)"
        return pattern
    end
end})


return SpecialHandlers