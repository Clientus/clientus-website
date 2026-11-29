export type Rate={min:number;base:number;max:number};
export type Rules={low:number;high:number;lowBps:number;highBps:number;lastBps:number;mode:"automatic"|"approval"|"manual"};
const integer=(n:number)=>Number.isSafeInteger(n);
export function priceNight(rate:Rate,rules:Rules,capacity:number,occupied:number){
 if(![rate.min,rate.base,rate.max,capacity,occupied,rules.low,rules.high,rules.lowBps,rules.highBps,rules.lastBps].every(integer)||rate.min<0||rate.min>rate.base||rate.base>rate.max||capacity<1||occupied<0||occupied>=capacity||rules.low<0||rules.high>100||rules.low>=rules.high||[rules.lowBps,rules.highBps,rules.lastBps].some(x=>x< -10000||x>100000)||!["automatic","approval","manual"].includes(rules.mode))throw new Error("Invalid rate or unavailable inventory");
 const occupancy=occupied*100/capacity;
 const adjustment=capacity-occupied===1?rules.lastBps:occupancy>=rules.high?rules.highBps:occupancy<=rules.low?rules.lowBps:0;
 const raw=rate.base*(10000+adjustment);
 if(!integer(raw))throw new Error("Price overflow");
 const suggested=Math.max(rate.min,Math.min(rate.max,Math.round(raw/10000)));
 return {suggested,price:rules.mode==="automatic"?suggested:rate.base,requiresApproval:rules.mode==="approval"&&suggested!==rate.base};
}
export function deposit(total:number,kind:"fixed"|"percent",value:number){
 if(!integer(total)||total<0||!integer(value)||value<0||!["fixed","percent"].includes(kind)||(kind==="percent"&&value>10000))throw new Error("Invalid deposit");
 const raw=total*value;if(kind==="percent"&&!integer(raw))throw new Error("Deposit overflow");
 const advance=Math.min(total,kind==="fixed"?value:Math.round(raw/10000));return {advance,balance:total-advance};
}
export function refund(paid:number,days:number,tiers:readonly {days:number;bps:number}[]){
 if(!integer(paid)||paid<0||!integer(days)||days<0||!tiers.length)throw new Error("Invalid refund");
 const sorted=[...tiers].sort((a,b)=>b.days-a.days);
 if(sorted.some((t,i)=>!integer(t.days)||t.days<0||!integer(t.bps)||t.bps<0||t.bps>10000||(i>0&&(t.days===sorted[i-1].days||t.bps>sorted[i-1].bps))))throw new Error("Invalid refund tiers");
 const bps=sorted.find(t=>days>=t.days)?.bps??0;const raw=paid*bps;if(!integer(raw))throw new Error("Refund overflow");const amount=Math.round(raw/10000);return {amount,retained:paid-amount};
}
