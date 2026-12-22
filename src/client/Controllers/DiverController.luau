--!strict
-- Diver role, client side. Going outside is stage 2. The scan from the airlock runs on the
-- server (DiverService); MissionController shows its progress.
-- init() must not yield; start() runs in its own thread.

local DiverController = {}

function DiverController.init() end

function DiverController.start() end

return DiverController
