import {quote} from "./availability";
type QuoteInput=Parameters<typeof quote>[0];
type Request={structureId:string;roomTypeId:string;arrival:string;departure:string;guests:number;planId:string;breakfast:boolean;requestId:string;acceptedPolicyVersion:number;acceptedTotal:number;acceptedCurrency:string};
type Result={id:string;request:Request;quotation:ReturnType<typeof quote>};
export interface ReservationTransaction {
 authorizeGuest(actorId:string,structureId:string):Promise<void>;
 hasEntitlement(structureId:string,key:string):Promise<boolean>;
 lockInventory(structureId:string,roomTypeId:string,arrival:string,departure:string):Promise<void>;
 findExisting(actorId:string,structureId:string,requestId:string):Promise<Result|null>;
 loadTrustedQuoteInput(request:Request):Promise<QuoteInput>;
 insertAndReserve(actorId:string,request:Request,quotation:ReturnType<typeof quote>):Promise<Result>;
}
export interface ReservationStore {
 // Adapter must use a real database transaction, tenant-scoped locks,
 // unique idempotency constraint and atomic inventory updates.
 transaction<T>(work:(tx:ReservationTransaction)=>Promise<T>):Promise<T>;
}
const same=(a:Request,b:Request)=>a.structureId===b.structureId&&a.roomTypeId===b.roomTypeId&&a.arrival===b.arrival&&a.departure===b.departure&&a.guests===b.guests&&a.planId===b.planId&&a.breakfast===b.breakfast&&a.requestId===b.requestId&&a.acceptedPolicyVersion===b.acceptedPolicyVersion&&a.acceptedTotal===b.acceptedTotal&&a.acceptedCurrency===b.acceptedCurrency;
export async function reservePremium(store:ReservationStore,actorId:string,request:Request){
 if(!actorId||!request.structureId||!request.roomTypeId||!request.planId||!request.requestId||request.requestId.length>128||!/^\d{4}-\d{2}-\d{2}$/.test(request.arrival)||!/^\d{4}-\d{2}-\d{2}$/.test(request.departure)||request.arrival>=request.departure)throw Error("Invalid request");
 return store.transaction(async tx=>{
 await tx.authorizeGuest(actorId,request.structureId);
 await tx.lockInventory(request.structureId,request.roomTypeId,request.arrival,request.departure);
 const existing=await tx.findExisting(actorId,request.structureId,request.requestId);
 if(existing){if(!same(existing.request,request))throw Error("Idempotency conflict");return existing}
 if(!await tx.hasEntitlement(request.structureId,"hotels_flexible_reservations"))throw Error("Premium entitlement required");
 const input=await tx.loadTrustedQuoteInput(request);
 if(input.structureId!==request.structureId||input.roomTypeId!==request.roomTypeId||input.arrival!==request.arrival||input.departure!==request.departure||input.guests!==request.guests||input.policy.id!==request.planId)throw Error("Quote scope mismatch");
 const q=quote(input);
 if(q.requiresApproval)throw Error("Rate approval required");
 if(q.policy.version!==request.acceptedPolicyVersion||q.total!==request.acceptedTotal||q.policy.currency!==request.acceptedCurrency)throw Error("Quote changed; acceptance required");
 return tx.insertAndReserve(actorId,request,q);
 });
}
