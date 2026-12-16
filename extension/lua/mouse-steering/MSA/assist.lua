local cfg = ac.INIConfig.scriptSettings():mapSection('SETTINGS', {
    STEERING_DEADZONE = 0.02,
    SMOOTHNESS = 0.25,
    DOFFB = false,
    FFBSENS = 0.25,
    SCROLL = 0.1,
    THROTTLE = 'W',
    BRAKE = 'S',
    FORCED = 'Shift',
    ALTTHROTTLE = '',
    ALTBRAKE = '',
    FORCEDAMOUNT = 1,
    ONPRESS = 0.33
})

-- Keep the accumulated axis unchanged: remap only the final steering output.
local steeringDeadzone = math.clamp(cfg.STEERING_DEADZONE, 0, 0.1)
local function applySteeringDeadzone(input)
    if steeringDeadzone == 0 then return input end
    local magnitude = math.abs(input)
    if magnitude <= steeringDeadzone then return 0 end
    local output = (magnitude - steeringDeadzone) / (1 - steeringDeadzone)
    return input < 0 and -output or output
end

if ac.getPatchVersionCode() <= 3467 then function ac.isControllerBrakePressed() end end --To tell AC shut up bc this function doesn't exist in CSP 0.2.11 or below version.

local isFirstGas, isFirstBrake = true, true
local gasFinal, brakeFinal, steerFinal = 0, 0, 0
local wheel, lastFrameScrolled = 0, 0
local fNet = 0

function script.update(dt, deltaX)
    if ac.getUI().mouseWheel ~= 0 and lastFrameScrolled + 1 < ac.getSim().frame then lastFrameScrolled, wheel = ac.getSim().frame, ac.getUI().mouseWheel
    else wheel = 0 end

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
    ac.getJoypadState().steer = applySteeringDeadzone(steerFinal)
    ac.getJoypadState().gas = math.lerp(ac.getCar(0).gas, gasFinal, cfg.SMOOTHNESS)
    ac.getJoypadState().brake = math.lerp(ac.getCar(0).brake, brakeFinal, cfg.SMOOTHNESS)
end
