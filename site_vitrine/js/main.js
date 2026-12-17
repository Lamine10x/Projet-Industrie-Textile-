/* J.COCO Atelier Batik — comportement du site vitrine (version ZCode). */
(function () {
  "use strict";
  var C = window.JCOCO;
  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };

  function lienWhatsApp(message) {
    return "https://wa.me/" + C.whatsapp + (message ? "?text=" + encodeURIComponent(message) : "");
  }
  function ouvrirWhatsApp(message) {
    var url = lienWhatsApp(message);
    // Sans l'option "noopener" : avec elle, window.open renvoie toujours null et
    // le site serait remplacé par WhatsApp en plus du nouvel onglet.
    var w = window.open(url, "_blank");
    if (w) w.opener = null;
    else window.location.href = url;
  }
  function fcfa(n) {
    return n.toLocaleString("fr-FR").replace(/\u202f| /g, "\u00a0") + "\u00a0FCFA";
  }
  function nombre(n) { return n.toLocaleString("fr-FR").replace(/\u202f| /g, "\u00a0"); }
  function echapper(t) {
    return String(t).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }

  // ------------------------------------------------ liens WhatsApp et contacts
  $$("[data-wa]").forEach(function (a) {
    a.href = lienWhatsApp(a.getAttribute("data-wa"));
    a.target = "_blank";
    a.rel = "noopener";
  });
  $("#lien-tel").textContent = C.whatsappAffiche;
  var insta = $("#lien-insta");
  insta.href = "https://www.instagram.com/" + C.instagram + "/";
  insta.textContent = "@" + C.instagram;
  var nomInsta = "@" + C.instagram;
  ["#insta-nom", "#lien-insta-pied"].forEach(function (s) {
    var el = $(s);
    if (!el) return;
    el.textContent = s === "#insta-nom" ? nomInsta : "Instagram · " + nomInsta;
    el.href = "https://www.instagram.com/" + C.instagram + "/";
  });
  ["#lien-email", "#pied-email"].forEach(function (s) {
    var a = $(s);
    a.href = "mailto:" + C.email + "?subject=" + encodeURIComponent("Demande depuis le site J.COCO");
    a.textContent = C.email;
  });
  $("#texte-ville").textContent = C.ville;
  $("#texte-adresse").textContent = C.plusCode;
  $("#lien-itineraire").href = "https://www.google.com/maps/dir/?api=1&destination=" + encodeURIComponent(C.gps);
  $("#lien-fiche").href = "https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(C.ficheGoogle);
  $("#annee").textContent = new Date().getFullYear();

  // Photo « polaroid » de l'accueil (modifiable dans config.js › hero).
  var polaroid = $(".accueil__polaroid");
  if (C.hero && C.hero.polaroid) polaroid.src = C.hero.polaroid;

  // ------------------------------------------------ menu téléphone (panneau plein écran)
  var boutonMenu = $(".menu-bouton"), menu = $("#menu");
  function fermerMenu() {
    menu.classList.remove("ouvert");
    boutonMenu.setAttribute("aria-expanded", "false");
    boutonMenu.setAttribute("aria-label", "Ouvrir le menu");
    document.body.classList.remove("menu-ouvert");
  }
  boutonMenu.addEventListener("click", function () {
    var ouvert = menu.classList.toggle("ouvert");
    boutonMenu.setAttribute("aria-expanded", String(ouvert));
    boutonMenu.setAttribute("aria-label", ouvert ? "Fermer le menu" : "Ouvrir le menu");
    document.body.classList.toggle("menu-ouvert", ouvert);
  });
  $$("a", menu).forEach(function (a) { a.addEventListener("click", fermerMenu); });

  // ------------------------------------------------ vidéos Instagram
  // Une photo de l'atelier sert de couverture ; le reel Instagram n'est chargé
  // qu'au clic, pour économiser les données mobiles des visiteurs.
  var listeVideos = $("#videos-liste");
  var fleurAttente = '<svg viewBox="0 0 100 100" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width="6"><ellipse cx="50" cy="27" rx="13" ry="22"/><ellipse cx="50" cy="73" rx="13" ry="22"/><ellipse cx="27" cy="50" rx="22" ry="13"/><ellipse cx="73" cy="50" rx="22" ry="13"/></g></svg>';
  listeVideos.innerHTML = (C.videos || []).map(function (v, i) {
    var lien = (v.lien || v).split("?")[0].replace(/\/?$/, "/");
    var couverture = !v.photo ? "" :
      '<button class="video__couverture" type="button" aria-label="Voir la vidéo ' + (i + 1) + '">' +
      '<img src="' + echapper(v.photo) + '" alt="" loading="lazy">' +
      '<span class="video__lecture" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M5 3l16 9-16 9z"/></svg></span>' +
      '<span class="video__texte" aria-hidden="true">Voir la vidéo</span></button>';
    return '<li class="video" data-embed="' + echapper(lien) + 'embed/">' +
      '<div class="video__cadre"><div class="video__attente">' + fleurAttente + "<span>Chargement de la vidéo…</span></div>" + couverture + "</div>" +
      '<a class="video__lien" href="' + echapper(lien) + '" target="_blank" rel="noopener">▶ Ouvrir la vidéo ' + (i + 1) + " sur Instagram</a></li>";
  }).join("");
  $("#lien-insta-videos").href = "https://www.instagram.com/" + C.instagram + "/";

  function chargerVideo(li, i) {
    var ifr = document.createElement("iframe");
    ifr.src = li.getAttribute("data-embed");
    ifr.title = "Vidéo Instagram " + (i + 1) + " de l’atelier J.COCO";
    ifr.setAttribute("scrolling", "no");
    ifr.setAttribute("allowtransparency", "true");
    ifr.allow = "autoplay; encrypted-media; picture-in-picture; clipboard-write";
    ifr.addEventListener("load", function () { li.classList.add("charge"); });
    li.querySelector(".video__cadre").appendChild(ifr);
    setTimeout(function () { if (!li.classList.contains("charge")) li.classList.add("bloque"); }, 9000);
  }
  $$(".video", listeVideos).forEach(function (li, i) {
    var bouton = li.querySelector(".video__couverture");
    if (!bouton) { chargerVideo(li, i); return; }
    bouton.addEventListener("click", function () {
      chargerVideo(li, i);
      bouton.hidden = true;
      li.querySelector(".video__lien").focus({ preventScroll: true });
    });
  });

  // Flèches du carrousel
  function majFleches() {
    var max = listeVideos.scrollWidth - listeVideos.clientWidth - 4;
    $$("[data-defile]").forEach(function (b) {
      b.disabled = b.getAttribute("data-defile") === "-1" ? listeVideos.scrollLeft <= 4 : listeVideos.scrollLeft >= max;
    });
  }
  $$("[data-defile]").forEach(function (b) {
    b.addEventListener("click", function () {
      var carte = $(".video", listeVideos);
      var pas = carte ? carte.getBoundingClientRect().width + 22 : 360;
      listeVideos.scrollBy({ left: pas * Number(b.getAttribute("data-defile")), behavior: "smooth" });
    });
  });
  listeVideos.addEventListener("scroll", majFleches, { passive: true });
  window.addEventListener("resize", majFleches);
  majFleches();

  // ------------------------------------------------ ateliers : tarifs, déroulé, techniques, mosaïque
  var A = C.ateliers;
  $("#prix-adulte").textContent = nombre(A.adulte);
  $("#prix-enfant").textContent = nombre(A.enfant);
  $$('[data-prix="adulte"]').forEach(function (el) { el.textContent = nombre(A.adulte); });
  $$('[data-prix="enfant"]').forEach(function (el) { el.textContent = nombre(A.enfant); });
  $("#rappel-adulte").textContent = fcfa(A.adulte);
  $("#rappel-enfant").textContent = fcfa(A.enfant);
  $$("[data-duree]").forEach(function (el) { el.textContent = A.duree; });

  $("#deroule").innerHTML = C.deroule.map(function (e, i) {
    return '<li><span class="deroule__num">' + (i + 1) + "</span>" +
      '<figure><img src="' + echapper(e.image) + '" alt="" loading="lazy" decoding="async"></figure>' +
      '<div class="deroule__texte"><strong>' + echapper(e.titre) + "</strong><p>" + echapper(e.texte) + "</p></div></li>";
  }).join("");

  $("#mosaique").innerHTML = C.mosaique.map(function (m) {
    return '<li><img src="' + echapper(m.image) + '" alt="' + echapper(m.texte) + '" loading="lazy" decoding="async"><span>' + echapper(m.texte) + "</span></li>";
  }).join("");

  var choix = $("#choix-technique");
  $("#techniques").innerHTML = C.techniques.map(function (f) {
    return '<article class="formule">' +
      '<figure class="formule__media"><img src="' + echapper(f.image) + '" alt="" loading="lazy" decoding="async">' +
      '<span class="formule__chip">' + echapper(nombre(A.adulte)) + "\u00a0FCFA · " + echapper(A.duree) + "</span></figure>" +
      '<div class="formule__corps"><h3>' + echapper(f.nom) + "</h3><p>" + echapper(f.description) + "</p>" +
      '<button class="bouton bouton--ghost bouton--petit" type="button" data-choisir="' + echapper(f.id) + '">Choisir cette technique</button>' +
      "</div></article>";
  }).join("");
  choix.innerHTML = C.techniques.map(function (f) {
    return '<option value="' + echapper(f.id) + '">' + echapper(f.nom) + "</option>";
  }).join("");

  var form = $("#form-atelier");
  $$("[data-choisir]").forEach(function (b) {
    b.addEventListener("click", function () {
      choix.value = b.getAttribute("data-choisir");
      form.scrollIntoView({ behavior: "smooth", block: "start" });
      setTimeout(function () { form.nom.focus({ preventScroll: true }); }, 450);
    });
  });

  // La visite peut être réservée pour le jour même : on propose aujourd'hui comme première date.
  var maintenant = new Date();
  var aujourdhui = maintenant.getFullYear() + "-" + String(maintenant.getMonth() + 1).padStart(2, "0") + "-" + String(maintenant.getDate()).padStart(2, "0");
  form.date.min = aujourdhui;

  function techniqueChoisie() {
    return C.techniques.filter(function (f) { return f.id === choix.value; })[0];
  }
  function compte(champ) {
    var el = form.elements[champ];
    // On ramène la valeur saisie dans les bornes du champ (0 à 40) avant le calcul.
    var n = parseInt(el.value, 10);
    if (isNaN(n)) n = 0;
    var max = parseInt(el.max, 10);
    if (!isNaN(max) && n > max) n = max;
    return n > 0 ? n : 0;
  }
  function pluriel(n, mot) { return n + " " + mot + (n > 1 ? "s" : ""); }
  function participants() {
    var a = compte("adultes"), e = compte("enfants"), morceaux = [];
    if (a) morceaux.push(pluriel(a, "adulte"));
    if (e) morceaux.push(pluriel(e, "enfant"));
    return { adultes: a, enfants: e, total: a * A.adulte + e * A.enfant, texte: morceaux.join(" et ") };
  }
  function majTotal() {
    // Si le nombre saisi dépasse le maximum du champ, on corrige ce qui est affiché.
    ["adultes", "enfants"].forEach(function (c) {
      var el = form.elements[c], max = parseInt(el.max, 10);
      if (!isNaN(max) && parseInt(el.value, 10) > max) el.value = max;
    });
    var p = participants(), t = $("#total-atelier");
    t.classList.remove("pulse");
    void t.offsetWidth;
    t.classList.add("pulse");
    t.textContent = p.total ? "Total : " + fcfa(p.total) + " pour " + p.texte : "Indiquez le nombre d’adultes et d’enfants.";
  }
  form.addEventListener("input", majTotal);
  majTotal();

  function verifier(f, champs, zoneErreur) {
    var manquant = null;
    champs.forEach(function (nom) {
      var el = f.elements[nom], ok = el.checkValidity() && el.value.trim() !== "";
      el.setAttribute("aria-invalid", String(!ok));
      if (!ok && !manquant) manquant = el;
    });
    zoneErreur.textContent = manquant ? "Merci de compléter les champs en rouge." : "";
    if (manquant) manquant.focus();
    return !manquant;
  }
  function confirmer(id, texte) {
    var el = $(id);
    el.textContent = texte;
    el.classList.add("visible");
  }

  form.addEventListener("submit", function (e) {
    e.preventDefault();
    if (!verifier(form, ["nom", "technique", "date"], $("#erreur-atelier"))) return;
    var p = participants();
    ["adultes", "enfants"].forEach(function (c) { form.elements[c].setAttribute("aria-invalid", String(!p.total)); });
    if (!p.total) {
      $("#erreur-atelier").textContent = "Indiquez au moins un adulte ou un enfant.";
      form.adultes.focus();
      return;
    }
    var date = new Date(form.date.value + "T12:00:00").toLocaleDateString("fr-FR", { weekday: "long", day: "numeric", month: "long", year: "numeric" });
    var lignes = [
      "Bonjour J.COCO, je souhaite réserver un atelier batik (" + A.duree + ").",
      "",
      "• Nom : " + form.nom.value.trim(),
      "• Technique : " + techniqueChoisie().nom,
      "• Date souhaitée : " + date,
      "• Participants : " + p.texte,
      "• Total : " + fcfa(p.total),
    ];
    if (form.message.value.trim()) lignes.push("• Message : " + form.message.value.trim());
    ouvrirWhatsApp(lignes.join("\n"));
    $("#erreur-atelier").textContent = "";
    confirmer("#ok-atelier", "✓ WhatsApp s’est ouvert avec votre demande : appuyez sur « Envoyer » pour la transmettre. Nous répondons rapidement.");
  });

  var formPro = $("#form-pro");
  function demandePro() {
    if (!verifier(formPro, ["nom", "type", "message"], $("#erreur-pro"))) return null;
    // Téléphone facultatif : contrôlé seulement s'il est rempli.
    var tel = formPro.telephone, telephone = tel.value.trim();
    tel.setAttribute("aria-invalid", String(!tel.checkValidity()));
    if (!tel.checkValidity()) {
      $("#erreur-pro").textContent = "Vérifiez le numéro de téléphone, par exemple +225 01 23 45 67 89.";
      tel.focus();
      return null;
    }
    return {
      sujet: "Demande pro : " + formPro.type.value + " (" + formPro.nom.value.trim() + ")",
      lignes: [
        "Bonjour J.COCO, je vous contacte depuis votre site (espace pros).",
        "",
        "• De la part de : " + formPro.nom.value.trim(),
      ].concat(telephone ? ["• Téléphone : " + telephone] : [], [
        "• Demande : " + formPro.type.value,
        "• Détails : " + formPro.message.value.trim(),
      ]),
    };
  }
  formPro.addEventListener("submit", function (e) {
    e.preventDefault();
    var d = demandePro();
    if (d) {
      ouvrirWhatsApp(d.lignes.join("\n"));
      $("#erreur-pro").textContent = "";
      confirmer("#ok-pro", "✓ WhatsApp s’est ouvert avec votre demande : appuyez sur « Envoyer » pour la transmettre.");
    }
  });
  $("#pro-email").addEventListener("click", function () {
    var d = demandePro();
    if (!d) return;
    window.location.href = "mailto:" + C.email + "?subject=" + encodeURIComponent(d.sujet) + "&body=" + encodeURIComponent(d.lignes.join("\r\n"));
    confirmer("#ok-pro", "✓ Votre messagerie s’ouvre avec votre demande : appuyez sur « Envoyer ». Si rien ne s’ouvre, écrivez-nous à " + C.email + " ou utilisez WhatsApp.");
  });
  var adressePro = $("#pro-email-adresse");
  adressePro.href = "mailto:" + C.email;
  adressePro.textContent = C.email;

  // ------------------------------------------------ carte (chargée à la demande, plus léger)
  $("#charger-carte").addEventListener("click", function () {
    var ifr = document.createElement("iframe");
    ifr.src = "https://www.google.com/maps?q=" + encodeURIComponent(C.gps) + "&z=17&output=embed";
    ifr.title = "Carte : position de l’atelier J.COCO à Grand-Bassam";
    ifr.loading = "lazy";
    ifr.referrerPolicy = "no-referrer-when-downgrade";
    this.replaceWith(ifr);
  });

  // ------------------------------------------------ animations
  var moinsDAnimations = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // Apparitions au défilement : [sélecteur, variante, décalage en cascade]
  var regles = [
    [".section__tete > div", "gauche", false],
    [".tarif", "zoom", true],
    [".soustitre", "", false],
    [".deroule li", "", true],
    [".formule", "zoom", true],
    [".mosaique li", "zoom", true],
    [".reservation__texte", "gauche", false],
    ["#form-atelier", "droite", false],
    [".puce", "", true],
    [".videos__entete > div", "", false],
    [".video", "droite", true],
    [".videos__suivre", "", false],
    [".offre", "gauche", true],
    ["#form-pro", "droite", false],
    [".faq details", "", true],
    [".venir > div:first-child", "gauche", false],
    [".carte", "zoom", false],
  ];
  var aObserver = [];
  regles.forEach(function (r) {
    $$(r[0]).forEach(function (el, i) {
      el.classList.add("apparait");
      if (r[1]) el.classList.add("apparait--" + r[1]);
      if (r[2]) el.style.setProperty("--i", i % 3);
      aObserver.push(el);
    });
  });
  // Éléments qui ont leur propre animation (rideau photo, ligne des étapes).
  aObserver.push($(".atelier__photo"));
  var etapes = $("[data-etapes]");
  $$("li", etapes).forEach(function (li, i) { li.style.setProperty("--i", i); });
  aObserver.push(etapes);

  if ("IntersectionObserver" in window && !moinsDAnimations) {
    var obs = new IntersectionObserver(function (entrees) {
      entrees.forEach(function (en) {
        if (en.isIntersecting) { en.target.classList.add("visible"); obs.unobserve(en.target); }
      });
    }, { threshold: 0.15, rootMargin: "0px 0px -40px 0px" });
    aObserver.forEach(function (el) { obs.observe(el); });

    // Lien du menu actif selon la section affichée.
    var liens = {};
    $$("a[href^='#']", menu).forEach(function (a) { liens[a.getAttribute("href").slice(1)] = a; });
    var obsMenu = new IntersectionObserver(function (entrees) {
      entrees.forEach(function (en) {
        var a = liens[en.target.id];
        if (!a) return;
        if (en.isIntersecting) {
          $$("a.actif", menu).forEach(function (x) { x.classList.remove("actif"); });
          a.classList.add("actif");
        }
      });
    }, { rootMargin: "-45% 0px -50% 0px" });
    $$("main section[id]").forEach(function (sec) { obsMenu.observe(sec); });
  } else {
    aObserver.forEach(function (el) { el.classList.add("visible"); });
  }

  // Défilement : en-tête compact.
  var entete = $(".entete"), demande = false;
  function auDefilement() {
    demande = false;
    entete.classList.toggle("compact", window.scrollY > 40);
  }
  window.addEventListener("scroll", function () {
    if (!demande) { demande = true; requestAnimationFrame(auDefilement); }
  }, { passive: true });
  auDefilement();

  // Bouton WhatsApp flottant : apparaît après l'animation d'accueil.
  setTimeout(function () { $(".wa-flottant").classList.add("visible"); }, moinsDAnimations ? 0 : 1200);
})();
