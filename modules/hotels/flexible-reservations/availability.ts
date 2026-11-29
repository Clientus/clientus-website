import {priceNight,type Rate,type Rules} from "./pricing";
import {snapshot,type Policy} from "./policy";
export type Inventory={structureId:string;roomTypeId:string;date:string;capacity:number;occupied:number};
export type Season={start:string;end:string;rate:Rate};
const DAY=86400000;
function parse(s:string){const n=Date.parse(s+"T00:00:00Z");if(!Number.isFinite(n)||new Date(n).toISOString().slice(0,10)!==s)throw Error("Invalid date");return n}
export function quote(input:{structureId:string;roomTypeId:string;arrival:string;departure:string;booking:string;inventory:readonly Inventory[];seasons:readonly Season[];fallback:Rate;rules:Rules;policy:Policy;guests:number;maxGuests:number;breakfastPerGuest:number}){
 const a=parse(input.arrival),b=parse(input.departure),n=(b-a)/DAY;
 if(!input.structureId||!input.roomTypeId||!Number.isInteger(n)||n<1||n>365||a<parse(input.booking)||!Number.isSafeInteger(input.guests)||!Number.isSafeInteger(input.maxGuests)||input.guests<1||input.guests>input.maxGuests||!Number.isSafeInteger(input.breakfastPerGuest)||input.breakfastPerGuest<0)throw Error("Invalid stay");
 for(const s of input.seasons)if(parse(s.start)>parse(s.end))throw Error("Invalid season");
 const nights=Array.from({length:n},(_,i)=>{
 const date=new Date(a+i*DAY).toISOString().slice(0,10);
 const rows=input.inventory.filter(x=>x.structureId===input.structureId&&x.roomTypeId===input.roomTypeId&&x.date===date);
 if(rows.length!==1)throw Error("Missing or duplicate inventory");
 const seasons=input.seasons.filter(s=>s.start<=date&&date<=s.end);if(seasons.length>1)throw Error("Overlapping seasons");
 return {date,...priceNight(seasons[0]?.rate??input.fallback,input.rules,rows[0].capacity,rows[0].occupied)};
 });
 const roomTotal=nights.reduce((sum,x)=>sum+x.price,0),breakfast=input.breakfastPerGuest*input.guests*n;
 if(!Number.isSafeInteger(roomTotal)||!Number.isSafeInteger(breakfast)||!Number.isSafeInteger(roomTotal+breakfast))throw Error("Amount overflow");
 return {structureId:input.structureId,roomTypeId:input.roomTypeId,arrival:input.arrival,departure:input.departure,guests:input.guests,nights,roomTotal,breakfast,requiresApproval:nights.some(x=>x.requiresApproval),...snapshot(input.policy,roomTotal+breakfast,input.booking,input.arrival)};
}
// Advisory calculation only: persistence must recheck inventory and entitlement
// in the same server transaction that creates a reservation.
