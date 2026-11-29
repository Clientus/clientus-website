import {deposit,refund} from "./pricing";
export type Timing={kind:"booking"|"beforeArrival"|"checkin"|"property";days:number};
export type Policy={id:string;version:number;currency:string;adjustmentBps:number;depositKind:"fixed"|"percent";depositValue:number;advanceDue:Timing;balanceDue:Timing;refunds:{days:number;bps:number}[];quoteValidityDays:number;noShowBps:number;earlyDepartureBps:number};
const day=86400000;
function date(s:string){if(!/^\d{4}-\d{2}-\d{2}$/.test(s))throw Error("Invalid date");const n=Date.parse(s+"T00:00:00Z");if(!Number.isFinite(n)||new Date(n).toISOString().slice(0,10)!==s)throw Error("Invalid date");return n}
const iso=(n:number)=>new Date(n).toISOString().slice(0,10);
export function deadline(t:Timing,booking:string,arrival:string):string|null{
 const b=date(booking),a=date(arrival);if(a<b||!Number.isSafeInteger(t.days)||t.days<0||t.days>365||!["booking","beforeArrival","checkin","property"].includes(t.kind))throw Error("Invalid deadline");
 return t.kind==="property"?null:t.kind==="booking"?booking:t.kind==="checkin"?arrival:iso(Math.max(b,a-t.days*day));
}
export function snapshot(p:Policy,base:number,booking:string,arrival:string){
 if(!p.id||!Number.isSafeInteger(p.version)||p.version<1||! /^[A-Z]{3}$/.test(p.currency)||!Number.isSafeInteger(base)||base<0||!Number.isSafeInteger(p.adjustmentBps)||p.adjustmentBps< -10000||p.adjustmentBps>100000||!Number.isSafeInteger(p.quoteValidityDays)||p.quoteValidityDays<1||p.quoteValidityDays>365||[p.noShowBps,p.earlyDepartureBps].some(n=>!Number.isSafeInteger(n)||n<0||n>10000))throw Error("Invalid policy");
 const raw=base*(10000+p.adjustmentBps);if(!Number.isSafeInteger(raw))throw Error("Amount overflow");
 const total=Math.round(raw/10000),amounts=deposit(total,p.depositKind,p.depositValue);
 refund(0,0,p.refunds);
 const advanceDue=deadline(p.advanceDue,booking,arrival),balanceDue=deadline(p.balanceDue,booking,arrival);
 if(amounts.advance>0&&amounts.balance>0&&((advanceDue===null&&balanceDue!==null)||(advanceDue&&balanceDue&&advanceDue>balanceDue)))throw Error("Invalid payment order");
 return {policy:{...p,advanceDue:{...p.advanceDue},balanceDue:{...p.balanceDue},refunds:p.refunds.map(t=>({...t}))},total,...amounts,advanceDue,balanceDue,quoteExpires:iso(Math.min(date(arrival),date(booking)+p.quoteValidityDays*day))};
}
