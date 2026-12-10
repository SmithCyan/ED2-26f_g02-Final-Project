// Regenerate assets from the team's original Canvas drawing functions.
// Requires Node.js and @napi-rs/canvas (npm install @napi-rs/canvas).
const fs = require('fs'), vm = require('vm'), path = require('path');
let canvasModule;
try { canvasModule = require('@napi-rs/canvas'); }
catch { canvasModule = require(require.resolve('@napi-rs/canvas', {paths:[process.env.CODEX_PRIMARY_RUNTIME_NODE_MODULES]})); }
const {createCanvas} = canvasModule;
const source = fs.readFileSync(path.join(__dirname,'team_demo.html'),'utf8').split('<script>')[1].split('</script>')[0];
const canvas = createCanvas(3600,520);
const dummy = () => ({textContent:'',innerHTML:'',className:'',classList:{add(){},remove(){}},addEventListener(){},dataset:{}});
const box = {canvas, fs, out:path.join(__dirname,'../assets'), performance:{now:()=>0}, requestAnimationFrame(){}, document:{getElementById:id=>id==='game'?canvas:dummy(), querySelectorAll:()=>[],addEventListener(){}}, console};
vm.createContext(box);
vm.runInContext(source,box);
vm.runInContext(`
clock=1; cameraX=0;
fs.writeFileSync(out+'/world.json',JSON.stringify({places:PLACES,buildings:BUILDINGS,headlines:HEADLINES,people:PEOPLE_STARTS,drones:DRONE_ROUTES,cars:CAR_STARTS},null,2));
for(const place of Object.values(PLACES)) {
 ctx.clearRect(0,0,3600,520); ctx.fillStyle='#1b1a1c'; ctx.fillRect(0,0,3600,520);
 whereIAm=place.id;
 if(!place.indoors){drawSky();drawEmptyLots();drawBuildings();drawGround();}
 else if(place.id==='home') drawHomeInside(place);
 else if(place.id==='market') drawMarketInside(place);
 else if(place.id==='facility') drawFacilityInside(place);
 else drawClinicInside(place);
 for(const platform of place.platforms) drawPlatform(platform);
 for(const thing of place.things) {thing.alreadyRead=true; drawThing(thing);}
 fs.writeFileSync(out+'/'+place.id+'.png',canvas.toBuffer('image/png'));
}
`,box);
console.log('Exported original city, rooms, props and story data.');
