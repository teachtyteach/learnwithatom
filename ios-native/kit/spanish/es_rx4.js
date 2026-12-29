/* the standards pack: two moves in a row, and what a set of choices looks like */
const esSl=s=>{const m=s.match(/^# (left|right|up|down)(?: and # (up|down))?$/);return m?`# ${ES_DIR[m[1]]}${m[2]?' y # '+ES_DIR[m[2]]:''}`:null};
const esImp=s0=>{const s=s0[0].toLowerCase()+s0.slice(1);let m;
  if(s==='reflect over the #-axis')return 'refleja sobre el eje #';if(m=s.match(/^rotate #( clockwise| counterclockwise)? about the origin$/))return `rota #${m[1]?(/counter/.test(m[1])?' en sentido contrario al reloj':' en el sentido del reloj'):''} alrededor del origen`;
  if(/^dilate by # from the origin$/.test(s))return 'dilata por # desde el origen';if(m=s.match(/^translate (.+)$/)){const z=esSl(m[1]);return z&&'traslada '+z}return null};
const esCap=s=>s&&s[0].toUpperCase()+s.slice(1);
ES_RX.push(
  [/^((?:Reflect|Rotate|Translate|Dilate) .+), then (.+?)\.?$/,m=>{const a=esImp(m[1]),b=esImp(m[2]);return a&&b?`${esCap(a)}, luego ${b}`+(/\.$/.test(m[0])?'.':''):null}],
  [/^((?:Reflect|Rotate|Translate|Dilate) [^,]+?)(\.?)$/,m=>{const a=esImp(m[1]);return a?esCap(a)+m[2]:null}],
  [/^(# (?:left|right|up|down)(?: and # (?:up|down))?)(\.?)$/,m=>{const a=esSl(m[1]);return a?a+m[2]:null}],
  [/^A (reflection over the #-axis|rotation of #|translation # left)([:.])$/,m=>({r:m[1][1]==='e'?'Una reflexión sobre el eje #':'Una rotación de #',t:'Una traslación de # a la izquierda'})[m[1][0]]+m[2]],
  [/^(Millimeters|Meters|Kilometers|Miles|Inches|Feet|Yards|Grams|Milligrams|Kilograms|Tons|Pounds|Ounces)( give a number that is easy to picture)?\.$/,m=>{const u={Millimeters:'milímetros',Meters:'metros',Kilometers:'kilómetros',Miles:'millas',Inches:'pulgadas',Feet:'pies',Yards:'yardas',Grams:'gramos',Milligrams:'miligramos',Kilograms:'kilogramos',Tons:'toneladas',Pounds:'libras',Ounces:'onzas'}[m[1]];return m[2]?`Con ${u} sale un número fácil de imaginar.`:esCap(u)+'.'}],
  [/^(Hose|Printer|Runner) ([AB])(:| follows #\.| fills the tank faster\.| prints faster\.| runs faster\.|\.)$/,m=>{const n={Hose:'La manguera',Printer:'La impresora',Runner:'El corredor'}[m[1]]+' '+m[2];return n+({':':':','.':'.',' follows #.':' sigue la regla #.',' fills the tank faster.':' llena el tanque más rápido.',' prints faster.':' imprime más rápido.',' runs faster.':' corre más rápido.'})[m[3]]}],
  [/^The graph shows (Hose|Printer|Runner) A\.$/,m=>`La gráfica muestra ${{Hose:'la manguera',Printer:'la impresora',Runner:'el corredor'}[m[1]]} A.`],
  [/^Cup ([AB]) is a (cone|cylinder) with radius # cm and height # cm\.$/,m=>`El vaso ${m[1]} es un ${m[2]==='cone'?'cono':'cilindro'} con radio de # cm y altura de # cm.`],
  [/^Cup ([AB])(:| holds more\.|\.)$/,m=>`El vaso ${m[1]}${m[2]===' holds more.'?' tiene más capacidad.':m[2]}`],
  [/^Point ([A-D])( is far away from the pattern)?\.$/,m=>m[2]?`El punto ${m[1]} está lejos del patrón.`:`Punto ${m[1]}.`],
  [/^Line ([A-C]) goes through the middle of the points\.$/,m=>`La recta ${m[1]} pasa por el centro de los puntos.`],
  [/^From # to # (hours|minutes)(, the line (goes up|goes down|is flat))?\.$/,m=>`De # a # ${m[1]==='hours'?'horas':'minutos'}${m[2]?`, la línea ${{'goes up':'sube','goes down':'baja','is flat':'es plana'}[m[3]]}`:''}.`],
  [/^Angle ([ABC]) measures #\.$/,m=>`El ángulo ${m[1]} mide #.`],[/^What is the measure of angle ([ABC]′) \(in degrees\)\?$/,m=>`¿Cuánto mide el ángulo ${m[1]} (en grados)?`],[/^Angle ([ABC]′) = #\.$/,m=>`Ángulo ${m[1]} = #.`],
  [/^A calculator shows (.+)\.$/,m=>`Una calculadora muestra ${m[1]}.`],
  [/^This graph shows the (gas in a car|money in a jar|water in a tank|temperature|water in a pool|battery on a phone)\.$/,m=>`Esta gráfica muestra ${{'gas in a car':'la gasolina de un carro','money in a jar':'el dinero en un frasco','water in a tank':'el agua en un tanque',temperature:'la temperatura','water in a pool':'el agua en una piscina','battery on a phone':'la batería de un teléfono'}[m[1]]}.`],
  [/^When is it (increasing|decreasing|constant)\?$/,m=>`¿Cuándo es ${{increasing:'creciente',decreasing:'decreciente',constant:'constante'}[m[1]]}?`],
  [/^Which unit makes the most sense for (.+)\?$/,m=>{const k={'the distance from Denver to New York':'la distancia de Denver a Nueva York','the length of a football field':'el largo de una cancha de fútbol americano','the thickness of a hair':'el grosor de un cabello','the weight of a paper clip':'el peso de un clip','the weight of a truck':'el peso de un camión'}[m[1]];return k?`¿Qué unidad tiene más sentido para ${k}?`:null}],
  [/^Select ALL the expressions equal to (.+)\.$/,m=>`Selecciona TODAS las expresiones iguales a ${m[1]}.`],
  [/^Which one (fills the tank|prints|runs) faster\?$/,m=>({'fills the tank':'¿Cuál llena el tanque más rápido?',prints:'¿Cuál imprime más rápido?',runs:'¿Cuál corre más rápido?'})[m[1]]]);
