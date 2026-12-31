-- Monitor-local workspace labels for the Hyprland ID ranges in this dotfiles repo.
-- Each bar instance filters by its own output, then numbers that monitor's
-- workspaces from 1 in ascending global-ID order.

local RANGE = 1000000
local output = nil
local workspaces = {}
local activeId = nil
local requestPending = false
local refreshAgain = false
local loggedInitialRefresh = false
local subscriptionId = nil
local lastActiveId = nil
local activeness = {} -- id -> 0..1, how wide each slot currently is
local startActiveness = {}
local pillLeft = nil
local pillRight = nil
local startLeft = 0
local startRight = 0
local animationProgress = 1
local animationElapsed = 0
local animationDuration = 160
local isAnimating = false

local SLOT = 20
local ACTIVE_W = 34
local GAP = 2
local STEP = SLOT + GAP

local function monitorBase(name)
  if name == 'eDP-1' then
    return 1
  elseif name == 'HDMI-A-1' then
    return 1000001
  end
  return nil
end

local function focusWorkspace(id)
  noctalia.runAsync({
    'hyprctl',
    'dispatch',
    'hl.dsp.focus({ workspace = ' .. string.format('%q', tostring(id)) .. ' })'
  }, function(result)
    if result.exitCode ~= 0 then
      noctalia.log('Could not focus workspace ' .. tostring(id) .. ': ' .. result.stderr)
    end
  end)
end

local function clamp01(t)
  return math.max(0, math.min(1, t))
end

local function ease(t)
  if t < 0.5 then return 4 * t * t * t end
  local u = -2 * t + 2
  return 1 - u * u * u / 2
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

-- Start a new transition from whatever is on screen right now, so switching
-- again mid-animation does not jump.
local function retarget()
  if activeId == lastActiveId then return end
  if lastActiveId ~= nil and activeId ~= nil and pillLeft ~= nil then
    startActiveness = table.clone(activeness)
    startLeft, startRight = pillLeft, pillRight
    animationProgress = 0
    animationElapsed = 0
    isAnimating = true
    noctalia.setUpdateInterval(16)
  else
    isAnimating = false
    animationProgress = 1
  end
  lastActiveId = activeId
end

local function render()
  if output == nil then
    barWidget.setText('—')
    return
  end

  local base = monitorBase(output)
  if base == nil then
    barWidget.setText('?')
    return
  end

  local entries = {}
  for _, workspace in ipairs(workspaces) do
    if workspace.monitor == output
      and workspace.type == 'normal'
      and workspace.id ~= nil -- named workspaces (e.g. gaming) have no numeric id
      and workspace.id >= base
      and workspace.id < base + RANGE then
      table.insert(entries, workspace)
    end
  end
  table.sort(entries, function(a, b) return a.id < b.id end)

  if #entries == 0 then
    barWidget.render(ui.row({ gap = GAP, align = 'center' }, {
      ui.label({ text = '1' })
    }))
    return
  end

  local activeIndex = nil
  local widths = {}
  local total = (#entries - 1) * GAP
  local nextActiveness = {}
  for index, workspace in ipairs(entries) do
    local id = workspace.id
    local target = id == activeId and 1 or 0
    if target == 1 then activeIndex = index end
    local a = target
    if isAnimating then
      a = lerp(startActiveness[id] or 0, target, ease(animationProgress))
    end
    nextActiveness[id] = a
    widths[index] = SLOT + (ACTIVE_W - SLOT) * a
    total += widths[index]
  end
  activeness = nextActiveness

  -- Liquid pill: the leading edge runs ahead, the trailing edge catches up.
  local squash = 1
  if activeIndex == nil then
    pillLeft, pillRight = nil, nil
  else
    local left = (activeIndex - 1) * STEP
    local right = left + ACTIVE_W
    if isAnimating then
      local lead = ease(clamp01(animationProgress / 0.65))
      local trail = ease(clamp01((animationProgress - 0.3) / 0.7))
      local forward = left + right > startLeft + startRight
      left = lerp(startLeft, left, forward and trail or lead)
      right = lerp(startRight, right, forward and lead or trail)
      squash = 1 - 0.18 * math.sin(math.pi * animationProgress)
    end
    pillLeft, pillRight = left, right
  end

  local circles = {}
  local labels = {}
  local x = 0
  for index, workspace in ipairs(entries) do
    local id = workspace.id
    local width = widths[index]
    local center = x + width / 2
    local covered = pillLeft ~= nil and center >= pillLeft and center <= pillRight
    x += width + GAP

    table.insert(circles, ui.box({
      key = 'bg' .. tostring(id),
      width = width,
      height = SLOT,
      radius = SLOT / 2,
      fill = 'secondary'
    }))
    table.insert(labels, ui.row({
      key = tostring(id),
      width = width,
      height = SLOT,
      align = 'center',
      justify = 'center',
      tooltip = output .. ' · Workspace ' .. tostring(index),
      onClick = function() focusWorkspace(id) end
    }, {
      ui.label({
        text = tostring(index),
        fontSize = 10,
        fontWeight = 'medium',
        color = covered and 'on_primary' or 'on_secondary'
      })
    }))
  end

  -- Three stacked layers (circles, pill, numbers): translateY pulls the lower
  -- column rows back onto the first one.
  barWidget.render(ui.column({ width = total, height = SLOT, gap = 0 }, {
    ui.row({ key = 'circles', height = SLOT, gap = GAP }, circles),
    ui.row({ key = 'pill', height = SLOT, translateY = -SLOT }, {
      ui.box({
        width = pillLeft ~= nil and pillRight - pillLeft or 0,
        height = SLOT,
        radius = SLOT / 2,
        fill = 'primary',
        visible = pillLeft ~= nil,
        translateX = pillLeft or 0,
        scaleY = squash
      })
    }),
    ui.row({ key = 'labels', height = SLOT, gap = GAP, translateY = -2 * SLOT }, labels)
  }))
end

local function refresh()
  if requestPending then
    refreshAgain = true
    return
  end
  requestPending = true
  local accepted = noctalia.runAsync(
    'hyprctl -j workspaces && printf __MONITORS__ && hyprctl -j monitors',
    function(result)
      requestPending = false
      if result.exitCode ~= 0 then
        noctalia.log('Workspace query failed: ' .. result.stderr)
        return
      end
      local workspaceJson, monitorJson = result.stdout:match('^(.-)__MONITORS__(.+)$')
      if workspaceJson == nil or monitorJson == nil then
        noctalia.log('Could not parse Hyprland workspace/monitor response')
        return
      end
      local decodedWorkspaces, workspaceError = noctalia.json.decode(workspaceJson)
      local decodedMonitors, monitorError = noctalia.json.decode(monitorJson)
      if decodedWorkspaces == nil or decodedMonitors == nil then
        noctalia.log('Could not decode Hyprland response: ' .. tostring(workspaceError or monitorError))
        return
      end

      workspaces = decodedWorkspaces
      activeId = nil
      for _, monitor in ipairs(decodedMonitors) do
        if monitor.name == output and monitor.activeWorkspace ~= nil then
          activeId = monitor.activeWorkspace.id
          break
        end
      end

      retarget()

      if not loggedInitialRefresh then
        noctalia.log('Monitor workspace widget ready on ' .. output .. ' (' .. tostring(#workspaces) .. ' global workspaces)')
        loggedInitialRefresh = true
      end
      render()
      if refreshAgain then
        refreshAgain = false
        refresh()
      end
    end,
    2000
  )
  if not accepted then requestPending = false end
end

local relevantEvents = {
  workspace = true, workspacev2 = true, focusedmon = true, focusedmonv2 = true,
  createworkspace = true, createworkspacev2 = true, destroyworkspace = true,
  destroyworkspacev2 = true, moveworkspace = true, moveworkspacev2 = true,
  renameworkspace = true
}

function update()
  output = barWidget.outputName()
  if subscriptionId == nil then
    subscriptionId = noctalia.compositor.subscribe({}, function(event, _data)
      if event == 'reset' then
        workspaces = {}
        activeId = nil
        refresh()
      elseif relevantEvents[event] then
        refresh()
      end
    end)
    if subscriptionId == nil then
      noctalia.log('Compositor event subscription unavailable; using 1s refresh fallback')
      noctalia.setUpdateInterval(1000)
    else
      noctalia.setUpdateInterval(60000)
    end
    refresh()
  end

  if isAnimating then
    animationElapsed = animationElapsed + 16
    animationProgress = math.min(1, animationElapsed / animationDuration)
    if animationProgress >= 1 then
      animationProgress = 1
      isAnimating = false
      noctalia.setUpdateInterval(subscriptionId == nil and 1000 or 60000)
    end
    render()
  end
end
