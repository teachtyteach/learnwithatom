(function(){var L="en";try{L=localStorage.getItem("atom:lang")==="es"?"es":"en"}catch(e){}
function go(l){if(l===L)return;try{localStorage.setItem("atom:lang",l)}catch(e){}if(window.atomLangSave)atomLangSave(l);location.reload()}
addEventListener("click",function(e){var b=e.target.closest&&e.target.closest("[data-setlang]");if(b){e.preventDefault();e.stopPropagation();go(L==="es"?"en":"es")}},true);
addEventListener("change",function(e){if(e.target.matches&&e.target.matches("[data-langsel]"))go(e.target.value)},true);
document.addEventListener("DOMContentLoaded",function(){document.querySelectorAll("[data-setlang]").forEach(function(b){b.textContent=L==="es"?"English":"Español"});document.querySelectorAll("[data-langsel]").forEach(function(s){s.value=L})})})();
