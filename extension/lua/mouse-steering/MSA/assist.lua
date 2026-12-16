local cfg = ac.INIConfig.scriptSettings():mapSection('SETTINGS', {
    SMOOTHNESS = 0.25,
    DOFFB = false,
    FFBSENS = 0.25,
    SCROLL = 0.1,
    DYNAMICSCROLLING = false,
    THROTTLE = 'W',
    BRAKE = 'S',
    FORCED = 'Shift',
    ALTTHROTTLE = '',
    ALTBRAKE = '',
    FORCEDAMOUNT = 1,
    ONPRESS = 0.33
})

if ac.getPatchVersionCode() <= 3467 then function ac.isControllerBrakePressed() end end --To tell AC shut up bc this function doesn't exist in CSP 0.2.11 or below version.

local isFirstGas, isFirstBrake = true, true
local gasFinal, brakeFinal, steerFinal = 0, 0, 0
local wheel, lastFrameScrolled = 0, 0
local fNet = 0
local lastFrameIndex = 0
local frame = {{}, {}}
local time = 0
local wps = 0

function script.update(dt, deltaX)
    if ac.getUI().mouseWheel ~= 0 and lastFrameScrolled + 1 < ac.getSim().frame then lastFrameScrolled, wheel = ac.getSim().frame, ac.getUI().mouseWheel
    else wheel = 0 end
    if cfg.DYNAMICSCROLLING then
        if lastFrameIndex - 1 < ac.getSim().frame then --running in frame rate
            lastFrameIndex = ac.getSim().frame
            wps = 0
            table.insert(frame[1], wheel)
            table.insert(frame[2], ac.getSim().dt)
            time = time + ac.getSim().dt
            while time >= .5 do
                time = time - table.remove(frame[2], 1)
                table.remove(frame[1], 1)
            end
            for i = 1, #frame[1] do wps = wps + math.abs(frame[1][i]) end
        end
        wheel = math.sign(wheel) * (math.exp(wps / 10) - 1) --uses e cuz why not? :D
    end

    --Mouse Steering--
    steerFinal = math.clamp(steerFinal + deltaX, -1, 1)
    if cfg.DOFFB then
        fNet = fNet + ac.getJoypadState().ffb * cfg.FFBSENS / 100
        fNet = fNet - fNet * .5
        steerFinal = math.clamp(steerFinal - fNet, -1, 1)
    end

    --Throttle Part--
    if ac.isControllerGasPressed() or ac.isKeyDown(ac.KeyIndex[cfg.THROTTLE]) or ac.isKeyDown(ac.KeyIndex[cfg.ALTTHROTTLE]) then
        if isFirstGas then gasFinal, isFirstGas = cfg.ONPRESS, false end
        if ac.isKeyDown(ac.KeyIndex[cfg.FORCED]) and cfg.FORCEDAMOUNT ~= 0 then gasFinal = cfg.FORCEDAMOUNT end
        gasFinal = math.clamp(gasFinal + wheel * cfg.SCROLL, 0, 1)
    else gasFinal, isFirstGas = 0, true end

    --Brake Part--
    if ac.isControllerBrakePressed() or ac.isKeyDown(ac.KeyIndex[cfg.BRAKE]) or ac.isKeyDown(ac.KeyIndex[cfg.ALTBRAKE]) then
        if isFirstBrake then brakeFinal, isFirstBrake = cfg.ONPRESS, false end
        if ac.isKeyDown(ac.KeyIndex[cfg.FORCED]) and cfg.FORCEDAMOUNT ~= 0 then brakeFinal = cfg.FORCEDAMOUNT end
        brakeFinal = math.clamp(brakeFinal + wheel * cfg.SCROLL, 0, 1)
    else brakeFinal, isFirstBrake = 0, true end

    --Output Part-
    ac.getJoypadState().steer = steerFinal
    ac.getJoypadState().gas = math.lerp(ac.getCar(0).gas, gasFinal, cfg.SMOOTHNESS)
    ac.getJoypadState().brake = math.lerp(ac.getCar(0).brake, brakeFinal, cfg.SMOOTHNESS)
end
