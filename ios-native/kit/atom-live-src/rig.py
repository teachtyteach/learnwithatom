"""Atom's pieces, redrawn as clean shapes over Tyler's drawing. Units: Tyler's own (his 1024 page). Standing up, the middle of the nozzle mouth is 0,0 and up is minus.
Drawn here in the pixels of the traced picture: x = (px-428.2)/2, y = (py-759.4)/2."""
import re, json
N='#1B2550'
def g(body): return f'<g transform="translate(-214.1 -379.7) scale(.5)" stroke-linejoin="round" stroke-linecap="round">{body}</g>'
st=f'stroke="{N}" stroke-width="14"'
FINL='M262 330 L178 360 C112 398 64 500 49 606 C98 566 150 546 204 536 L204 470 L262 470 Z'
FINR='M598 330 L684 360 C748 398 797 500 812 611 C762 570 708 552 655 543 L655 470 L598 470 Z'
P={}
P['finl']=g(f'<clipPath id="fl"><path d="{FINL}"/></clipPath><path d="{FINL}" fill="#F43F5E"/><g clip-path="url(#fl)"><path d="M190 414 C140 442 104 500 94 566 L130 580 L280 540 L280 380Z" fill="#BE2A47"/><path d="M182 352 C104 392 58 500 44 610 L62 596 C76 506 116 412 186 372Z" fill="#FDB4C0"/></g><path d="{FINL}" fill="none" {st}/>')
P['finr']=g(f'<clipPath id="fr"><path d="{FINR}"/></clipPath><path d="{FINR}" fill="#F43F5E"/><g clip-path="url(#fr)"><path d="M676 352 C756 384 800 500 816 612 C790 520 748 430 680 398Z" fill="#BE2A47"/></g><path d="{FINR}" fill="none" {st}/>')
# nozzle: the mouth is a curve you look up into, and it runs up under the collar
NZ='M352 520 L336 560 L306 655 L320 662 C322 648 330 642 342 640 C398 628 462 628 516 640 C528 643 536 650 538 663 L552 657 L524 560 L508 520 Z'
P['nozzle']=g(f'<clipPath id="nz"><path d="{NZ}"/></clipPath><path d="{NZ}" fill="#9AA9C1"/><g clip-path="url(#nz)"><path d="M470 520 L474 670 L580 680 L560 500Z" fill="#6E80A1"/><path d="M384 560 C388 556 402 558 402 568 L388 650 L368 654Z" fill="#CDD6E3"/><path d="M320 556 H540 V570 H320Z" fill="{N}" opacity=".28"/></g><path d="{NZ}" fill="none" {st}/>')
BOX='M302 50 H560 C638 50 683 95 683 172 V398 C683 475 638 520 560 520 H302 C224 520 179 475 179 398 V172 C179 95 224 50 302 50Z'
pod=lambda x,c,extra: f'<rect x="{x}" y="209" width="{66}" height="134" rx="24" fill="{c}"/>{extra}<rect x="{x}" y="209" width="{66}" height="134" rx="24" fill="none" {st}/>'
P['head']=g(
 '<clipPath id="pl"><rect x="146" y="209" width="66" height="134" rx="24"/></clipPath>'
 + pod(146,'#F43F5E','<g clip-path="url(#pl)"><rect x="140" y="300" width="80" height="60" fill="#BE2A47"/></g><rect x="156" y="226" width="12.500" height="56" rx="6.200" fill="#FDC3CC"/>')
 + pod(650,'#BE2A47','')
 + f'<rect x="297" y="500" width="266" height="51" rx="20" fill="#7888AA"/><clipPath id="co"><rect x="297" y="500" width="266" height="51" rx="20"/></clipPath><g clip-path="url(#co)"><rect x="290" y="534" width="290" height="24" fill="#55648A"/></g><rect x="297" y="500" width="266" height="51" rx="20" fill="none" {st}/>'
 + f'<clipPath id="bx"><path d="{BOX}"/></clipPath><path d="{BOX}" fill="#A3B1CD"/><g clip-path="url(#bx)">'
 + '<path d="M150 20 H642 V356 C642 430 594 470 520 470 L236 471 C214 471 200 462 194 440 L150 420Z" fill="#E1E9F2"/>'
 + '<path d="M150 20 H700 V160 L645 118 C600 88 520 72 430 69 C330 72 250 82 214 104 C196 118 190 150 190 200 C192 300 197 390 206 462 C196 456 186 430 184 400 L150 380Z" fill="#FFFFFF"/></g>'
 + '<circle cx="230" cy="100" r="10.500" fill="#8D93AE"/><circle cx="633" cy="103" r="10.500" fill="#9AA0B8"/><circle cx="229" cy="465" r="10.500" fill="#7F89A9"/><circle cx="631" cy="467" r="10.500" fill="#5C698F"/>'
 + f'<path d="{BOX}" fill="none" {st}/>')
P['logo']=g('<g fill="none" stroke="#F97316" stroke-width="8.500"><ellipse cx="431" cy="112" rx="47" ry="21" transform="rotate(33 431 112)"/><ellipse cx="431" cy="112" rx="47" ry="21" transform="rotate(-33 431 112)"/></g><circle cx="431" cy="112" r="10.800" fill="#F97316"/>')
P['ant']=f'<path d="M2 -352 V-396" stroke="{N}" stroke-width="18" stroke-linecap="butt" fill="none"/><path d="M2 -352 V-396" stroke="#8FA0BF" stroke-width="5.500" fill="none"/><circle cx="2" cy="-418.500" r="18.500" fill="#FBBF24" stroke="{N}" stroke-width="7"/><path d="M-11 -410 a15 15 0 0 0 26 0 a18 18 0 0 1 -26 0" fill="#F59E0B"/><ellipse cx="-3" cy="-425.500" rx="6" ry="4.400" fill="#fff"/>'
P['ant']=P['ant'].replace('cx="-3" cy="-425.500"','cx="2" cy="-427"')
json.dump(P,open('parts.json','w'))
# ---- eyes, and the list with the size of every piece, for the web and for the app ----
P['eye']=f'<circle cy="7" r="51" fill="#A3B1CD"/><circle r="51.500" fill="{N}"/><circle r="44.500" fill="#1E293B"/>'
P['iris']='<circle r="38.200" fill="#2563EB"/><circle cy="-4.500" r="26.800" fill="#38BDF8"/><ellipse cx="0" cy="-21" rx="13.200" ry="9.400" transform="rotate(9 0 -21)" fill="#fff"/><circle cx="1" cy="17" r="4.900" fill="#D9F1FE"/>'
BOX={'finl':[-198,-222,-78,-68],'finr':[80,-222,200,-68],'nozzle':[-68,-126,69,-41],'ant':[-22,-444,26,-350],'head':[-149,-362,151,-96],'logo':[-26,-349,29,-298],'eye':[-54,-54,54,60],'iris':[-40,-40,40,40]}
METAL=['nozzle','head']
json.dump({'p':P,'b':BOX,'metal':METAL},open('parts.json','w'))
