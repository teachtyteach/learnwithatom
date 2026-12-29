/* patterns that repeat with many small changes */
const ES_V={doubled:'se duplica',tripled:'se triplica','cut in half':'se reduce a la mitad'},ES_X={One:'Un',Two:'Dos',Twice:'El doble de','Three times':'Tres veces','Four times':'Cuatro veces','Five times':'Cinco veces','Six times':'Seis veces'};
const ES_DIR={left:'a la izquierda',right:'a la derecha',up:'hacia arriba',down:'hacia abajo'},ES_THING={candle:'Una vela',drum:'Un tambor','soup can':'Una lata de sopa','water tank':'Un tanque de agua','fish tank':'Una pecera'};
function esMove(s){let m; // one move, as said after "is"
  if(m=s.match(/^dilated by a scale factor of (#|½) about the origin$/))return `se dilata con un factor de escala de ${m[1]} con centro en el origen`;
  if(m=s.match(/^reflected over the #-axis$/))return 'se refleja sobre el eje #';if(m=s.match(/^reflected over the line #$/))return 'se refleja sobre la recta #';
  if(m=s.match(/^rotated #( counterclockwise| clockwise)? about the origin$/))return `se rota #${m[1]?(/counter/.test(m[1])?' en sentido contrario al reloj':' en el sentido del reloj'):''} alrededor del origen`;
  if(m=s.match(/^translated # (left|right|up|down)$/))return `se traslada # ${ES_DIR[m[1]]}`;return null}
const ES_TR={rotation:'una rotación de #',refl:'una reflexión',trans:'una traslación',dil:'una dilatación con un factor de escala de #'};
const esKind=s=>/^a # rotation$/.test(s)?ES_TR.rotation:/^a reflection$/.test(s)?ES_TR.refl:/^a translation$/.test(s)?ES_TR.trans:/^a dilation by a scale factor of #$/.test(s)?ES_TR.dil:null;
const ES_RX=[
  [/^# is (.+?), then (.+?)\.$/,m=>{const a=esMove(m[1]),b=esMove(m[2]);return a&&b?`# ${a} y luego ${b}.`:null}],
  [/^A figure goes through (.+?), then (.+?)\.$/,m=>{const a=esKind(m[1]),b=esKind(m[2]);return a&&b?`Una figura pasa por ${a} y luego por ${b}.`:null}],
  [/^(Point # is translated|# is translated|A figure slides) # ?(?:units?)? ?(left|right) and # ?(?:units?)? ?(up|down)\.$/,m=>`${m[1][0]==='A'?'Una figura se desliza':m[1][0]==='P'?'El punto # se traslada':'# se traslada'} # ${ES_DIR[m[2]]} y # ${ES_DIR[m[3]]}.`],
  [/^After a translation # (left|right) and # (up|down), ([A-Z]′) is at #\.$/,m=>`Después de una traslación de # ${ES_DIR[m[1]]} y # ${ES_DIR[m[2]]}, ${m[3]} está en #.`],
  [/^After a reflection over the #-axis, ([A-Z]′) is at #\.$/,m=>`Después de una reflexión sobre el eje #, ${m[1]} está en #.`],
  [/^After a #( clockwise| counterclockwise)? rotation about the origin, ([A-Z]′) is at #\.$/,m=>`Después de una rotación de #${m[1]?(/counter/.test(m[1])?' en sentido contrario al reloj':' en el sentido del reloj'):''} alrededor del origen, ${m[2]} está en #.`],
  [/^Where was ([A-Z])( before)?\?$/,m=>`¿Dónde estaba ${m[1]}${m[2]?' antes':''}?`],[/^Where is ([A-Z]′)\?$/,m=>`¿Dónde está ${m[1]}?`],[/^Where does ([A-Z]) end up\?$/,m=>`¿Dónde termina ${m[1]}?`],
  [/^(Twice|Three times|Four times|Five times|Six times) a number (plus|minus) # is #\.$/,m=>`${ES_X[m[1]]} un número ${m[2]==='plus'?'más':'menos'} # es #.`],
  [/^A (candle|drum|soup can|water tank|fish tank) is a cylinder with radius # (in|ft|cm) and height # (?:in|ft|cm)\.$/,m=>{const u={in:'pulg',ft:'pies',cm:'cm'}[m[2]];return `${ES_THING[m[1]]} es un cilindro con radio de # ${u} y altura de # ${u}.`}],
  [/^Find the volume of a cylinder with (radius|diameter) #( cm| in)? and height #( cm| in)?\.$/,m=>{const u=m[2]?(m[2]===' cm'?' cm':' pulg'):'';return `Halla el volumen de un cilindro con ${m[1]==='radius'?'radio':'diámetro'} de #${u} y altura de #${u}.`}],
  [/^If a (cylinder|sphere|cone)'s (radius|height|radius and height) (?:is|are both) (doubled|tripled|cut in half), its volume is multiplied by what number\?$/,m=>{const w={cylinder:'del cilindro',sphere:'de la esfera',cone:'del cono'}[m[1]],b=m[2]==='radius and height';return `Si ${b?'el radio y la altura':m[2]==='radius'?'el radio':'la altura'} ${w} ${b?ES_V[m[3]].replace('duplica','duplican').replace('triplica','triplican').replace('reduce','reducen'):ES_V[m[3]]}, ¿por qué número se multiplica su volumen?`}],
  [/^Of the students who chose (\w+), what percent are in #th grade\?$/,m=>`De los estudiantes que escogieron ${m[1]}, ¿qué porcentaje está en #.º grado?`],
  [/^What percent of #th (?:grade students|graders) chose (\w+)\?$/,m=>`¿Qué porcentaje de los estudiantes de #.º grado escogió ${m[1]}?`],
  [/^What percent of ALL students are #th grade students who chose (\w+)\?$/,m=>`¿Qué porcentaje de TODOS los estudiantes son de #.º grado y escogieron ${m[1]}?`],
  [/^Use the (\w+) column total\.$/,m=>`Usa el total de la columna ${m[1]}.`]
];
