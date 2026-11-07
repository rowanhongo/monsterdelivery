--!strict
-- Monetization/receipts
--
-- OWNS: ProcessReceipt for developer products: idempotent grants keyed by PurchaseId (recorded in the profile before PurchaseGranted).
--
-- STUB. Product ids are placeholders (id = 0) in shared/config/Products.luau.

local receipts = {}

function receipts.init() end

function receipts.start() end

return receipts
