const el = id => document.getElementById(id);
function say(message) { el("status").textContent=message }
function download(name,data) {
 const a=document.createElement("a");
 a.download=name; a.href=URL.createObjectURL(new Blob([data]));
 a.click(); setTimeout(()=>URL.revokeObjectURL(a.href),10000);
}
const board=el("board"),types=Array.from(el("type").options,o=>o.value);
let items=[["TEXT",4,5,5,"Warehouse"],["QR",4,16,0.5,"4711"]],selected=0;
const dimension=id=>Number(el(id).value);
const valid=x=>Number.isFinite(x)&&x>=0.01&&x<=500;
const group=new Set();
function draw(){
 const bounds=items.map(([type,x,y,s,t])=>{
   const matrix=["QR","DATAMATRIX"].includes(type);
   return [x,y,x+(matrix?s*29:type==="TEXT"?s*t.length*.55:40),y+(matrix?s*29:s)];
 });
 el("warnings").textContent=bounds.some(([x,y,a,b],i)=>a>dimension("w")||b>dimension("h")||bounds.slice(0,i).some(([p,q,r,t])=>x<r&&p<a&&y<t&&q<b))?"Possible clipping or overlap. Approximate sizes only. Check SVG before printing.":"";

 const w=dimension("w"),h=dimension("h");
 board.replaceChildren();
 board.style.aspectRatio=w+"/"+h;
 board.style.maxWidth=Math.min(1000,600*w/h)+"px";
 board.style.backgroundSize=500/w+"% "+500/h+"%";
 items.forEach((row,i)=>{
  const b=document.createElement("button");
  b.textContent=row[0]+" "+row[4];
  b.className=group.has(row)||i===selected?"active":"";
  b.setAttribute("aria-pressed",String(!!b.className));
  function place(){
   b.style.left=row[1]*100/w+"%";b.style.top=row[2]*100/h+"%";
   el("rows").value=items.map(x=>x.join(";")).join("\n");
  }
  function select(more){
   if(!more)group.clear();else if(items[selected])group.add(items[selected]);
   group.add(row);
  }
  // Enter or Space; a pointer is handled below and reports a count of clicks
  b.onclick=e=>{if(e.detail)return;select(e.shiftKey);selected=i;draw();board.children[i].focus()};
  b.onkeydown=e=>{
   const move={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,-1],ArrowDown:[0,1]}[e.key];
   if(!move)return;
   e.preventDefault();
   if(!group.has(row)){select(false);selected=i}
   const [dx,dy]=move.map(n=>n*dimension("snap")),rows=items.filter(r=>group.has(r));
   if(rows.every(r=>r[1]+dx>=0&&r[1]+dx<w&&r[2]+dy>=0&&r[2]+dy<h))for(const r of rows){r[1]+=dx;r[2]+=dy}
   draw();board.children[i].focus();
  };
  b.onpointerdown=e=>{
   select(e.shiftKey);
   const moving=items.map((r,j)=>({r,j,x:r[1],y:r[2]})).filter(v=>group.has(v.r));
   b.setPointerCapture(e.pointerId);selected=i;
   const x=e.clientX,y=e.clientY,a=row[1],c=row[2];
   b.onpointermove=m=>{
    const grid=dimension("snap"),snap=n=>Math.round(n/grid)*grid;
    const dx=snap(a+(m.clientX-x)*w/board.clientWidth)-a,dy=snap(c+(m.clientY-y)*h/board.clientHeight)-c;
    if(moving.some(p=>p.x+dx<0||p.y+dy<0||p.x+dx>=w||p.y+dy>=h))return;
    for(const p of moving){
      p.r[1]=p.x+dx;p.r[2]=p.y+dy;
      board.children[p.j].style.left=p.r[1]*100/w+"%";
      board.children[p.j].style.top=p.r[2]*100/h+"%";
    }
    place();
   };
   b.onlostpointercapture=()=>draw();
  };
  board.append(b);place();
 });
 if(!items.length)el("rows").value="";
}
function check(rows,w,h){
 return Number.isInteger(w)&&Number.isInteger(h)&&valid(w)&&valid(h)&&w>=5&&h>=5&&Array.isArray(rows)&&rows.length<=80&&rows.every(r=>Array.isArray(r)&&r.length===5&&types.includes(r[0])&&Number.isInteger(r[1])&&r[1]>=0&&r[1]<w&&Number.isInteger(r[2])&&r[2]>=0&&r[2]<h&&valid(r[3])&&typeof r[4]==="string"&&r[4].length<=80&&r[4]&&!/[;\r\n\u0000-\u001f]/.test(r[4]));
}
for(const id of ["w","h"])el(id).onchange=()=>{
 if(!check(items,dimension("w"),dimension("h"))){el(id).value=el(id).defaultValue;say("Check dimensions and positions.")}
 else {el(id).defaultValue=el(id).value;el("profile").value="";say("")}
 draw();
};
el("add").onclick=()=>{
 const next=[...items,[el("type").value,2,2,dimension("size"),el("value").value]];
 if(!check(next,dimension("w"),dimension("h")))return say("Check content and size. Use 1 to 80 characters without semicolons.");
 items=next;group.clear();selected=items.length-1;draw();say("");
};
el("remove").onclick=()=>{items=items.filter((row,i)=>i!==selected&&!group.has(row));group.clear();selected=0;draw()};
el("dpi").onchange=()=>{el("profile").value=""};
el("save").onclick=()=>download("label.json",JSON.stringify({w:dimension("w"),h:dimension("h"),dpi:dimension("dpi"),items},null,2));
el("file").onchange=async e=>{
 // a dialog closed without a file changes nothing, and the same file can be chosen again
 const file=e.target.files[0];if(!file)return;
 e.target.value="";
 try{
  if(file.size>50000)throw Error();
  const {w,h,dpi,items:rows}=JSON.parse(await file.text());
  if(!check(rows,w,h)||![8,12,24].includes(dpi))throw Error();
  for(const [k,v] of Object.entries({w,h,dpi}))el(k).defaultValue=el(k).value=v;
  items=rows;group.clear();selected=0;el("profile").value="";draw();say("");
 }catch{say("Invalid layout file")}
};
el("copy").onclick=async()=>{el("rows").select();try{await navigator.clipboard.writeText(el("rows").value);say("Copied")}catch{say("Copy the selected rows manually.")}};
el("code").onclick=()=>{
 if(!check(items,dimension("w"),dimension("h")))return say("Check layout.");
 let code="DATA(label) = zabapdoc_cl_adoc_label=>create( width = '"+dimension("w")+"' height = '"+dimension("h")+"' resolution = "+dimension("dpi")+" ).\n";
 for(const [kind,x,y,size,value] of items){
  const text=kind==="TEXT";
  code+="label->"+(text?"text(":"barcode( type = '"+kind+"'")+" x = '"+x+"' y = '"+y+"' "+(["QR","DATAMATRIX"].includes(kind)?"module":"height")+" = '"+size+"' "+(text?"text":"data")+" = '"+value.replaceAll("'","''")+"' ).\n";
 }
 download("label.abap",code+"DATA(zpl) = label->render( ).\n");
};
draw();

function batch(n){
 const start=dimension("start");
 if(!Number.isSafeInteger(start)||start<1||start>1e9||!Number.isInteger(n)||n<1||n>500||!items.length)throw Error("Check serial, count and elements.");
 return Array.from({length:n},(_,i)=>({w:dimension("w"),h:dimension("h"),dpi:dimension("dpi"),items:items.map(r=>[...r.slice(0,4),r[4].replaceAll("{SERIAL}",String(start+i))])}));
}
el("batch").onclick=()=>{try{download("batch.json",JSON.stringify(batch(dimension("count"))))}catch(e){say(e.message)}};
el("open").onclick=()=>{try{
 const [layout]=batch(1);
 sessionStorage.setItem("adoc.transfer.z2ui5_cl_label_editor",JSON.stringify({layout,until:Date.now()+60000}));
 location.assign("./");
}catch(e){say(e.message)}};

el("profile").onchange=()=>{
 if(!el("profile").value)return;
 const [w,h,dpi]=el("profile").value.split(",").map(Number);
 if(!check(items,w,h)){el("profile").value="";return say("Move anchors inside the new stock first.")}
 for(const [k,v] of Object.entries({w,h,dpi}))el(k).defaultValue=el(k).value=v;
 draw();say("");
};
for(const [id,index] of [["left",1],["top",2]])el(id).onclick=()=>{
 const rows=items.filter(item=>group.has(item));
 if(rows.length<2)return say("Use Shift to select several elements.");
 const pos=Math.min(...rows.map(r=>r[index]));
 for(const r of rows)r[index]=pos;
 draw();say("");
};
el("bound").onclick=()=>{
 try{
  const raw=el("records").value;
  if(raw.length>100000)throw Error();
  const data=JSON.parse(raw);
  if(!Array.isArray(data))throw Error();
  const output=batch(data.length);
  output.forEach((layout,i)=>{
   const record=data[i];
   if(!record||typeof record!=="object"||Array.isArray(record))throw Error();
   for(const r of layout.items)r[4]=r[4].replace(/\{([A-Z][A-Z0-9_]*)\}/g,(_,k)=>{
     if(!Object.hasOwn(record,k)||!["number","string"].includes(typeof record[k]))throw Error();
     return String(record[k]);
   });
   if(!check(layout.items,layout.w,layout.h))throw Error();
  });
  download("labels.json",JSON.stringify(output));say(output.length+" labels");
 }catch{say("Check fields and records. Use 1–500 rows, at most 100 KB, and valid label content.")}
};
