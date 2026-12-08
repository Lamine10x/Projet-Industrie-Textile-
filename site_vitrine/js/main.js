/* J.COCO Atelier Batik — comportement du site vitrine. */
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
    var w = window.open(url, "_blank", "noopener");
    if (!w) window.location.href = url;
  }
  function fcfa(n) {
    return n.toLocaleString("fr-FR").replace(/ | /g, " ") + " FCFA";
  }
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
  $("#texte-ville").textContent = C.ville;
  $("#texte-adresse").textContent = C.plusCode;
  $("#lien-itineraire").href = "https://www.google.com/maps/dir/?api=1&destination=" + encodeURIComponent(C.gps);
  $("#lien-fiche").href = "https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(C.ficheGoogle);
  $("#annee").textContent = new Date().getFullYear();

  // ------------------------------------------------ menu téléphone
  var boutonMenu = $(".menu-bouton"), menu = $("#menu");
  function fermerMenu() {
    menu.classList.remove("ouvert");
    boutonMenu.setAttribute("aria-expanded", "false");
    boutonMenu.setAttribute("aria-label", "Ouvrir le menu");
  }
  boutonMenu.addEventListener("click", function () {
    var ouvert = menu.classList.toggle("ouvert");
    boutonMenu.setAttribute("aria-expanded", String(ouvert));
    boutonMenu.setAttribute("aria-label", ouvert ? "Fermer le menu" : "Ouvrir le menu");
  });
  $$("a", menu).forEach(function (a) { a.addEventListener("click", fermerMenu); });

  // ------------------------------------------------ galerie
  var liste = $("#galerie-liste");
  liste.innerHTML = C.creations.map(function (p, i) {
    return '<li data-categorie="' + echapper(p.categorie) + '">' +
      '<button class="piece" type="button" data-index="' + i + '" aria-label="Agrandir : ' + echapper(p.titre) + '">' +
      '<span class="piece__image"><img src="' + echapper(p.image) + '" alt="' + echapper(p.titre + " — " + p.detail) + '" loading="lazy">' +
      (p.etiquette ? '<span class="piece__etiquette">' + echapper(p.etiquette) + "</span>" : "") + "</span>" +
      '<span class="piece__texte"><strong>' + echapper(p.titre) + "</strong><span>" + echapper(p.detail) + "</span></span>" +
      "</button></li>";
  }).join("");

  $$(".filtre").forEach(function (b) {
    b.addEventListener("click", function () {
      var f = b.getAttribute("data-filtre");
      $$(".filtre").forEach(function (x) {
        x.classList.toggle("actif", x === b);
        x.setAttribute("aria-pressed", String(x === b));
      });
      filtrer(f);
    });
  });

  // ------------------------------------------------ agrandissement
  var zoom = $("#zoom"), courant = 0;
  function visibles() {
    return $$("li:not([hidden]) .piece", liste).map(function (b) { return Number(b.getAttribute("data-index")); });
  }
  function afficher(i) {
    var p = C.creations[i];
    courant = i;
    var img = $("#zoom-img");
    img.classList.remove("change");
    void img.offsetWidth;
    img.classList.add("change");
    img.src = p.image;
    $("#zoom-img").alt = p.titre + " — " + p.detail;
    $("#zoom-titre").textContent = p.titre;
    $("#zoom-detail").textContent = p.detail;
    var wa = $("#zoom-wa");
    if (p.categorie === "atelier") {
      wa.textContent = "Réserver un atelier";
      wa.href = "#ateliers";
      wa.removeAttribute("target");
    } else {
      wa.textContent = "Demander cette pièce";
      wa.href = lienWhatsApp("Bonjour J.COCO, je suis intéressé(e) par la pièce « " + p.titre + " » vue sur votre site. Est-elle disponible ?");
      wa.target = "_blank";
      wa.rel = "noopener";
    }
  }
  function decaler(pas) {
    var v = visibles(), pos = v.indexOf(courant);
    afficher(v[(pos + pas + v.length) % v.length]);
  }
  liste.addEventListener("click", function (e) {
    var b = e.target.closest(".piece");
    if (!b) return;
    afficher(Number(b.getAttribute("data-index")));
    if (typeof zoom.showModal === "function") zoom.showModal(); else zoom.setAttribute("open", "");
  });
  function fermerZoom() { if (zoom.open) zoom.close ? zoom.close() : zoom.removeAttribute("open"); }
  $("#zoom-fermer").addEventListener("click", fermerZoom);
  $("#zoom-prec").addEventListener("click", function () { decaler(-1); });
  $("#zoom-suiv").addEventListener("click", function () { decaler(1); });
  $("#zoom-wa").addEventListener("click", function () { if (this.getAttribute("href") === "#ateliers") fermerZoom(); });
  zoom.addEventListener("click", function (e) { if (e.target === zoom) fermerZoom(); });
  zoom.addEventListener("keydown", function (e) {
    if (e.key === "ArrowLeft") decaler(-1);
    if (e.key === "ArrowRight") decaler(1);
  });
  // Glisser du doigt pour changer de photo.
  var departX = null;
  zoom.addEventListener("touchstart", function (e) { departX = e.touches[0].clientX; }, { passive: true });
  zoom.addEventListener("touchend", function (e) {
    if (departX === null) return;
    var dx = e.changedTouches[0].clientX - departX;
    if (Math.abs(dx) > 50) decaler(dx < 0 ? 1 : -1);
    departX = null;
  });

  // ------------------------------------------------ vidéos Instagram
  // Chaque reel est affiché dans un cadre Instagram direct (sans script externe, que
  // certains navigateurs bloquent), chargé seulement à l'approche de la section.
  var listeVideos = $("#videos-liste");
  var fleurAttente = '<svg viewBox="0 0 100 100" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width="6"><ellipse cx="50" cy="27" rx="13" ry="22"/><ellipse cx="50" cy="73" rx="13" ry="22"/><ellipse cx="27" cy="50" rx="22" ry="13"/><ellipse cx="73" cy="50" rx="22" ry="13"/></g></svg>';
  listeVideos.innerHTML = (C.videos || []).map(function (url, i) {
    var lien = url.split("?")[0].replace(/\/?$/, "/");
    return '<li class="video" data-embed="' + echapper(lien) + 'embed/">' +
      '<div class="video__cadre"><div class="video__attente">' + fleurAttente + "<span>Chargement de la vidéo…</span></div></div>" +
      '<a class="video__lien" href="' + echapper(lien) + '" target="_blank" rel="noopener">▶ Ouvrir la vidéo ' + (i + 1) + " sur Instagram</a></li>";
  }).join("");
  $("#lien-insta-videos").href = "https://www.instagram.com/" + C.instagram + "/";

  var videosChargees = false;
  function chargerVideos() {
    if (videosChargees) return;
    videosChargees = true;
    $$(".video", listeVideos).forEach(function (li, i) {
      var ifr = document.createElement("iframe");
      ifr.src = li.getAttribute("data-embed");
      ifr.title = "Vidéo Instagram " + (i + 1) + " de l’atelier J.COCO";
      ifr.setAttribute("scrolling", "no");
      ifr.setAttribute("allowtransparency", "true");
      ifr.allow = "autoplay; encrypted-media; picture-in-picture; clipboard-write";
      ifr.addEventListener("load", function () { li.classList.add("charge"); });
      li.querySelector(".video__cadre").appendChild(ifr);
      // Si le cadre est bloqué par le navigateur, on propose le lien à la place de l'attente.
      setTimeout(function () { if (!li.classList.contains("charge")) li.classList.add("bloque"); }, 9000);
    });
  }
  if ("IntersectionObserver" in window) {
    var obsVideos = new IntersectionObserver(function (e) {
      if (e[0].isIntersecting) { chargerVideos(); obsVideos.disconnect(); }
    }, { rootMargin: "800px 0px" });
    obsVideos.observe(listeVideos);
  } else {
    chargerVideos();
  }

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

  // ------------------------------------------------ formules et réservation
  var choix = $("#choix-formule");
  $("#formules").innerHTML = C.formules.map(function (f) {
    return '<article class="formule">' +
      '<img src="' + echapper(f.image) + '" alt="" loading="lazy">' +
      '<div class="formule__corps"><h3>' + echapper(f.nom) + "</h3><p>" + echapper(f.description) + "</p>" +
      '<div class="formule__infos"><span class="formule__prix">' + fcfa(f.prix) + " <small>/ personne</small></span>" +
      '<span class="formule__duree">' + echapper(f.duree) + "</span></div>" +
      '<button class="bouton bouton--petit" type="button" data-choisir="' + echapper(f.id) + '">Choisir cette formule</button>' +
      "</div></article>";
  }).join("");
  choix.innerHTML = C.formules.map(function (f) {
    return '<option value="' + echapper(f.id) + '">' + echapper(f.nom) + " — " + fcfa(f.prix) + "</option>";
  }).join("");

  var form = $("#form-atelier");
  $$("[data-choisir]").forEach(function (b) {
    b.addEventListener("click", function () {
      choix.value = b.getAttribute("data-choisir");
      majTotal();
      form.scrollIntoView({ behavior: "smooth", block: "start" });
      setTimeout(function () { form.nom.focus({ preventScroll: true }); }, 450);
    });
  });

  var demain = new Date(Date.now() + 864e5);
  form.date.min = demain.toISOString().slice(0, 10);

  function formuleChoisie() {
    return C.formules.filter(function (f) { return f.id === choix.value; })[0];
  }
  function majTotal() {
    var f = formuleChoisie(), n = parseInt(form.participants.value, 10);
    var t = $("#total-atelier");
    t.classList.remove("pulse");
    void t.offsetWidth;
    t.classList.add("pulse");
    t.textContent = f && n > 0 ? "Estimation : " + fcfa(f.prix * n) + " pour " + n + " personne" + (n > 1 ? "s" : "") : "";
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

  form.addEventListener("submit", function (e) {
    e.preventDefault();
    if (!verifier(form, ["nom", "formule", "date", "participants"], $("#erreur-atelier"))) return;
    var f = formuleChoisie(), n = parseInt(form.participants.value, 10);
    var date = new Date(form.date.value + "T12:00:00").toLocaleDateString("fr-FR", { weekday: "long", day: "numeric", month: "long", year: "numeric" });
    var lignes = [
      "Bonjour J.COCO, je souhaite réserver un atelier découverte.",
      "",
      "• Nom : " + form.nom.value.trim(),
      "• Formule : " + f.nom,
      "• Date souhaitée : " + date,
      "• Participants : " + n,
      "• Estimation : " + fcfa(f.prix * n),
    ];
    if (form.message.value.trim()) lignes.push("• Message : " + form.message.value.trim());
    ouvrirWhatsApp(lignes.join("\n"));
  });

  var formPro = $("#form-pro");
  formPro.addEventListener("submit", function (e) {
    e.preventDefault();
    if (!verifier(formPro, ["nom", "type", "message"], $("#erreur-pro"))) return;
    ouvrirWhatsApp([
      "Bonjour J.COCO, je vous contacte depuis votre site (espace pros).",
      "",
      "• De la part de : " + formPro.nom.value.trim(),
      "• Demande : " + formPro.type.value,
      "• Détails : " + formPro.message.value.trim(),
    ].join("\n"));
  });

  // ------------------------------------------------ carte (chargée à la demande, plus léger)
  $("#charger-carte").addEventListener("click", function () {
    var ifr = document.createElement("iframe");
    ifr.src = "https://www.google.com/maps?q=" + encodeURIComponent(C.gps) + "&z=17&output=embed";
    ifr.title = "Carte : position de l’atelier J.COCO à Grand-Bassam";
    ifr.loading = "lazy";
    ifr.referrerPolicy = "no-referrer-when-downgrade";
    this.replaceWith(ifr);
  });

  // ------------------------------------------------ filtres de la galerie (sortie puis entrée)
  function filtrer(f) {
    var items = $$("li", liste);
    var garder = function (li) { return f === "tout" || li.getAttribute("data-categorie") === f; };
    items.forEach(function (li) { if (!li.hidden && !garder(li)) li.classList.add("sort"); });
    setTimeout(function () {
      var n = 0;
      items.forEach(function (li) {
        li.classList.remove("sort", "entre", "apparait");
        li.hidden = !garder(li);
        if (!li.hidden) {
          li.style.setProperty("--i", n++);
          void li.offsetWidth;
          li.classList.add("entre");
        }
      });
    }, moinsDAnimations ? 0 : 260);
  }

  // ------------------------------------------------ animations
  var moinsDAnimations = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // Apparitions au défilement : [sélecteur, variante, décalage en cascade]
  var regles = [
    [".section .surtitre, .section h2, .section .intro, .etapes__titre, .filtres", "", false],
    [".atelier__texte", "gauche", false],
    [".pastille-carte", "", true],
    [".galerie li", "", true],
    [".formule", "zoom", true],
    [".video", "droite", true],
    [".videos__suivre", "", false],
    [".reservation__texte", "gauche", false],
    ["#form-atelier", "droite", false],
    [".offre", "gauche", true],
    ["#form-pro", "droite", false],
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

  // Défilement : barre de progression, en-tête compact, profondeur de la photo d'accueil.
  var racine = document.documentElement, entete = $(".entete"), fond = $(".accueil__fond"), demande = false;
  function auDefilement() {
    demande = false;
    var y = window.scrollY, max = racine.scrollHeight - window.innerHeight;
    racine.style.setProperty("--p", max > 0 ? (y / max).toFixed(4) : 0);
    entete.classList.toggle("compact", y > 40);
    if (!moinsDAnimations && y < window.innerHeight * 1.2) fond.style.setProperty("--parallaxe", (y * 0.35).toFixed(1) + "px");
  }
  window.addEventListener("scroll", function () {
    if (!demande) { demande = true; requestAnimationFrame(auDefilement); }
  }, { passive: true });
  auDefilement();

  // Bouton WhatsApp flottant : apparaît après l'animation d'accueil.
  setTimeout(function () { $(".wa-flottant").classList.add("visible"); }, moinsDAnimations ? 0 : 1400);

  // Inclinaison 3D des créations sous la souris (ordinateur seulement).
  if (!moinsDAnimations && window.matchMedia("(hover: hover) and (pointer: fine)").matches) {
    liste.addEventListener("pointermove", function (e) {
      var b = e.target.closest(".piece");
      if (!b) return;
      var r = b.getBoundingClientRect();
      var x = (e.clientX - r.left) / r.width - 0.5, y = (e.clientY - r.top) / r.height - 0.5;
      b.style.setProperty("--ry", (x * 10).toFixed(2) + "deg");
      b.style.setProperty("--rx", (-y * 10).toFixed(2) + "deg");
    });
    liste.addEventListener("pointerout", function (e) {
      var b = e.target.closest(".piece");
      if (b && !b.contains(e.relatedTarget)) { b.style.removeProperty("--rx"); b.style.removeProperty("--ry"); }
    });
  }
})();
