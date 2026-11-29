# Production integration — Hotels flexible reservations
Verified via Lovable SQL on 2026-11-29.
Existing tables: hospitality_properties, hospitality_room_types, hospitality_rooms, hospitality_rate_plans, hospitality_rate_rules, hospitality_reservations, hospitality_direct_booking_intents, shared_reservation_inventory_allocations, hospitality_folios.
Reuse hospitality_direct_booking_quote/submit/cancel/expire and hospitality_reservation_create/set_status. Do not deploy inventory-reference.sql. Existing allocation adapter shared_reservation_allocate_hospitality must be reviewed together with its callers and capacity guards before changing concurrency behavior.
Catalog row registered: hotels_flexible_reservations, CHF 10 monthly, disabled, hidden, coming_soon, annual price unconfirmed. No Stripe IDs. Do not enable until entitlement, property scope, server quote acceptance and UI are verified.
Existing analytics modules: analytics CHF 10/month and ops_operations_analytics CHF 5/month. Review coverage before introducing a Hotels report addon.
Next: extend existing rate plans/rules with validated versioned configuration; persist accepted terms in reservation-linked records; integrate with existing allocation and folio services. Keep existing core behavior unchanged. Test direct booking, OTA, manual booking and cancellation together.
