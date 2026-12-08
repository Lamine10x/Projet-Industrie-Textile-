/*
 * ============================================================
 *  J.COCO Atelier Batik — contenu modifiable du site vitrine
 * ============================================================
 *  Pour changer un numéro, une photo, une création ou une
 *  formule d'atelier, il suffit de modifier ce fichier :
 *  le reste du site se met à jour tout seul.
 */
window.JCOCO = {
  // Numéro WhatsApp de l'atelier (format international, chiffres uniquement).
  whatsapp: "2250160845304",
  whatsappAffiche: "+225 01 60 84 53 04",

  instagram: "atelier.batik.jcoco",
  ville: "Grand-Bassam, Côte d’Ivoire",
  // Position exacte de l'atelier (fiche Google Maps « Atelier Batik j coco »).
  // Le Plus Code se lit dans Google Maps, sous l'adresse de la fiche.
  plusCode: "57VC+M5 Grand-Bassam",
  gps: "5.194188,-3.729563",
  ficheGoogle: "Atelier Batik j coco, Grand-Bassam",

  // Vidéos Instagram de l'atelier (coller le lien « Copier le lien » d'un reel).
  videos: [
    "https://www.instagram.com/reel/DKVoka7oRsm/",
    "https://www.instagram.com/reel/DcSci5-oKMr/",
    "https://www.instagram.com/reel/DbN0VeWtv0D/",
    "https://www.instagram.com/reel/DOcaOS_CNFB/",
  ],

  // Galerie : catégorie = "indigo", "couleurs" ou "atelier".
  creations: [
    {
      titre: "Batik Géométrique Bassam",
      detail: "Liane d’indigo brut · pagne 4 yards",
      image: "img/ponton_indigo_ocre.jpg",
      categorie: "indigo",
      etiquette: "Le plus demandé",
    },
    {
      titre: "Terres d’Ivoire & Ocre",
      detail: "Écorce et cire chaude · pagne 4 yards",
      image: "img/batik_oiseaux.jpg",
      categorie: "couleurs",
      etiquette: "Artisanat",
    },
    {
      titre: "Soleil de Sassandra",
      detail: "Savane dégradée · pagne 4 yards",
      image: "img/tiedye_jaune_turquoise.jpg",
      categorie: "couleurs",
      etiquette: "Édition",
    },
    {
      titre: "Coupon Prestige Bassam",
      detail: "Canting d’or royal · coupon 6 yards",
      image: "img/turquoise_motifs.jpg",
      categorie: "indigo",
      etiquette: "Prestige",
    },
    {
      titre: "Tampons Adinkra",
      detail: "Les tampons en bois de l’atelier, trempés dans la cire chaude",
      image: "img/tampons_adinkra.jpg",
      categorie: "atelier",
      etiquette: "Savoir-faire",
    },
    {
      titre: "Séchage au soleil",
      detail: "Les pièces sèchent en plein air après le bain de teinture",
      image: "img/sechage_carres.jpg",
      categorie: "atelier",
      etiquette: "Savoir-faire",
    },
  ],

  // Formules d'atelier découverte (mêmes formules que dans l'appli de gestion).
  formules: [
    {
      id: "tampons",
      nom: "Initiation aux tampons Adinkra",
      description: "Impression à la cire chaude avec les tampons en bois de l’atelier, puis bain de teinture.",
      prix: 15000,
      duree: "2 h",
      image: "img/tampons_adinkra.jpg",
    },
    {
      id: "peinture",
      nom: "Peinture batik au pinceau",
      description: "Dessin libre à la cire au pinceau et au tjanting, puis teinture en cuve d’indigo.",
      prix: 20000,
      duree: "3 h",
      image: "img/ponton_indigo_ocre.jpg",
    },
    {
      id: "tiedye",
      nom: "Tie-dye & teinture végétale",
      description: "Nouages et teinture en couleurs vives. Idéal en famille ou entre amis.",
      prix: 12000,
      duree: "2 h",
      image: "img/tiedye_jaune_turquoise.jpg",
    },
  ],
};
