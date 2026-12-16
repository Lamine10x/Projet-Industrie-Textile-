/*
 * ============================================================
 *  J.COCO Atelier Batik — contenu modifiable du site vitrine
 * ============================================================
 *  Pour changer un numéro, un tarif, une photo, une création ou
 *  une technique d'atelier, il suffit de modifier ce fichier :
 *  le reste du site se met à jour tout seul.
 */
window.JCOCO = {
  // Numéro WhatsApp de l'atelier (format international, chiffres uniquement).
  whatsapp: "2250160845304",
  whatsappAffiche: "+225 01 60 84 53 04",

  // Adresse e-mail de l'atelier (affichée dans « Nous trouver » et en bas de page).
  email: "coulibalykatinanj.coco@gmail.com",
  instagram: "atelier.batik.jcoco",
  ville: "Grand-Bassam, Côte d’Ivoire",
  // Position exacte de l'atelier (fiche Google Maps « Atelier Batik j coco »).
  plusCode: "57VC+M5 Grand-Bassam",
  gps: "5.194188,-3.729563",
  ficheGoogle: "Atelier Batik j coco, Grand-Bassam",

  // Photos de la composition d'accueil : la grande arche, la petite
  // photo « polaroid » inclinée. (Les tarifs s'affichent dans le ticket.)
  hero: {
    principale: "img/accueil_atelier.jpg",
    polaroid: "img/atelier_tampon_sourire.jpg",
  },

  // Ateliers découverte : un seul tarif, quelle que soit la technique choisie.
  ateliers: {
    duree: "2\u00a0h\u00a030",
    adulte: 10000,
    enfant: 5000,
  },

  // Techniques proposées pendant l'atelier (même tarif pour toutes).
  techniques: [
    {
      id: "tampons",
      nom: "Tampons Adinkra",
      description: "Choisissez vos symboles, trempez le tampon en bois dans la cire chaude et imprimez votre motif, puis bain de teinture.",
      image: "img/atelier_impression.jpg",
    },
    {
      id: "peinture",
      nom: "Peinture batik au pinceau",
      description: "Dessin libre à la cire au pinceau et au tjanting, puis teinture en cuve d’indigo.",
      image: "img/ponton_indigo_ocre.jpg",
    },
    {
      id: "tiedye",
      nom: "Tie-dye & teinture",
      description: "Nouages et teinture en couleurs vives. Idéal en famille ou entre amis.",
      image: "img/tiedye_jaune_turquoise.jpg",
    },
  ],

  // Déroulé d'un atelier, étape par étape (photo + texte).
  deroule: [
    { titre: "Accueil & symboles", texte: "On vous présente les symboles Adinkra et leur signification.", image: "img/atelier_symboles.jpg" },
    { titre: "Le choix des tampons", texte: "Chacun choisit les motifs qui lui parlent parmi nos tampons en bois.", image: "img/atelier_choix_tampons.jpg" },
    { titre: "Cire & impression", texte: "Le tampon passe dans la cire chaude, puis s’imprime sur le tissu.", image: "img/atelier_impression.jpg" },
    { titre: "Teinture avec l’équipe", texte: "Nos artisans vous guident pour le bain de couleur.", image: "img/atelier_equipe_conseils.jpg" },
    { titre: "Votre création", texte: "Après séchage, vous repartez avec votre pièce.", image: "img/pagne_adinkra_blanc.jpg" },
  ],

  // Mosaïque « Ils ont créé leur batik chez J.COCO ».
  mosaique: [
    { image: "img/atelier_tampon_sourire.jpg", texte: "Un tampon, un symbole, un sourire" },
    { image: "img/atelier_plage.jpg", texte: "Atelier en plein air, face à l’océan" },
    { image: "img/atelier_tas_tampons.jpg", texte: "Des dizaines de tampons sculptés à la main" },
    { image: "img/atelier_fiches_symboles.jpg", texte: "Les fiches des symboles Adinkra" },
    { image: "img/atelier_groupe_tampons.jpg", texte: "En groupe, avec l’équipe J.COCO" },
    { image: "img/atelier_preparation.jpg", texte: "Les tables prêtes pour l’impression" },
  ],

  // Vidéos Instagram de l'atelier (coller le lien « Copier le lien » d'un reel).
  // `photo` est l'image de couverture affichée avant le clic.
  videos: [
    { lien: "https://www.instagram.com/reel/DKVoka7oRsm/", photo: "img/atelier_tas_tampons.jpg" },
    { lien: "https://www.instagram.com/reel/DcSci5-oKMr/", photo: "img/sechage_carres.jpg" },
    { lien: "https://www.instagram.com/reel/DbN0VeWtv0D/", photo: "img/pagne_adinkra_cauris.jpg" },
    { lien: "https://www.instagram.com/reel/DOcaOS_CNFB/", photo: "img/equipe_pagnes.jpg" },
  ],
};
