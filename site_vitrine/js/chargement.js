// Écran de chargement : la fleur se trace à l'ocre, les lettres se teinturent,
// la ligne de couture se remplit, puis double rideau indigo/terre. ~1,9 s,
// coupé au plus tard à 4,2 s ou dès qu'on touche l'écran.
(function () {
  var racine = document.documentElement, debut = Date.now(), fini = false;
  var minimum = window.matchMedia("(prefers-reduced-motion: reduce)").matches ? 300 : 1900;
  racine.classList.add("js-chargement");
  function terminer() {
    if (fini) return;
    fini = true;
    racine.classList.add("chargement-fini");
    racine.classList.remove("js-chargement");
    setTimeout(function () { var c = document.getElementById("chargeur"); if (c) c.remove(); }, 950);
  }
  window.addEventListener("load", function () { setTimeout(terminer, Math.max(0, minimum - (Date.now() - debut))); });
  setTimeout(terminer, 4200);
  document.addEventListener("click", function (e) { if (e.target.closest && e.target.closest("#chargeur")) terminer(); });
})();
