-- AEM Commander adapter: tasks and logistics missions become navigator routes
local SUPPORTED = { ["UH-1H"] = true }
local routed = {}

AEM.on("route", function(e)
  if not (NavCopilot and NavCopilot.clearRoute and e.unit and e.unit:isExist()) then return end
  if not SUPPORTED[e.unit:getTypeName()] then return end
  local p = e.unit:getPoint()
  local points = { { x = p.x, z = p.z, name = "Start" } }
  for _, w in ipairs(e.points) do points[#points + 1] = w end
  NavCopilot.setRoute(e.gname, points)
  routed[e.gname] = true
  trigger.action.outTextForGroup(e.unit:getGroup():getID(),
    "Navigator: I have the new route, first stop " .. tostring(e.points[1].name) .. ".", 15)
end)

AEM.on("route_end", function(e)
  if not routed[e.gname] then return end
  routed[e.gname] = nil
  NavCopilot.clearRoute(e.gname)
end)
