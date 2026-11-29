# Clientus Hotels — Riservazioni flessibili e tariffe dinamiche

Status: implementation specification, not an active marketplace product.
Proposed stable key: hotels_flexible_reservations.
Monthly price: CHF 10 per structure. Annual price proposal: CHF 100, pending confirmation.
No additional Clientus per-booking commission for this module. External payment provider fees separate.

## Core
Standard reservations, availability, basic seasonal rates and on-site payment.

## Premium
Occupancy-based dynamic pricing, seasonal minimum/base/maximum rates, last-room adjustments, automatic/approval/manual pricing modes, multiple rate plans, refundable/non-refundable rates, fixed or percentage deposits, full payment, configurable due dates, quotes with expiry, graduated cancellation refunds, no-show and early departure penalties, reminders, room/season applicability, exceptional refunds, accepted policy history.

## Integration requirements
Use existing marketplace entitlement and billing infrastructure; do not introduce a parallel subscription system. Check entitlement server-side for premium configuration and new bookings, scoped to the structure. Preserve accepted policy snapshots and servicing of existing reservations after cancellation of the module. Never change historical booking conditions retroactively.
Store money in integer minor units with currency. Distinguish refunds of collected amounts from contractual penalties on total booking value. Validate schedules and cancellation tiers; use property timezone and explicit deadlines. Payment provider webhooks must be authenticated and idempotent. No automatic charge or refund without configured authorization.
Expose the same policy through website, guest app and Clientus Life. Require explicit acceptance before confirmation. Keep external payment fees separate.
Villa Margherita demo remains simulated and free; production entitlement to be agreed separately.

## Acceptance
Test tenant isolation, entitlement enforcement, rate plan eligibility, rounding, cancellation boundaries, quote expiry, payment deadlines, policy snapshots, subscription expiry and webhook replay. No live Stripe product or database migration until existing integration is inspected.
