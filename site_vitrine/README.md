# Site vitrine J.COCO Atelier Batik — version ZCode

Refonte du site vitrine : même contenu, mêmes photos, mêmes couleurs (terre, indigo, ocre,
sable) et même esprit batik, avec une nouvelle mise en page. Site statique (HTML, CSS,
JavaScript), sans serveur ni base de données, prêt pour Netlify.

## Ce qui change par rapport à la première version

- **Accueil éditorial** : titre plein cadre à gauche, composition photo à droite
  (photo en arche, polaroid incliné, ticket-tarifs façon coupon) au lieu d'une photo
  plein écran avec voile sombre.
- **Typographie** : Fraunces (titres expressifs, italiques ocre) + Instrument Sans (corps).
- **Numéros de section géants** (01 à 06) en contour, façon éditorial.
- **Déroulé de l'atelier** en frise verticale numérotée (photos alternées gauche/droite)
  au lieu de 5 colonnes horizontales.
- **Mosaïque de visiteurs** en mur de polaroids inclinés avec légende sous la photo.
- **Savoir-faire** sur fond indigo dégradé, étapes reliées par une ligne pointillée.
- **Écran de chargement « la cire révèle le motif »** (~1,9 s) : la fleur J.COCO se trace
  à l'ocre entourée de gouttes de cire, dans un cercle cousu qui tourne ; les lettres du
  nom se teintent comme dans le bain de couleur ; une ligne de couture indique la
  progression ; puis sortie en double rideau (vague indigo, frange terre). Un clic
  (« Touchez pour entrer ») le ferme immédiatement.
- Le formulaire de réservation, l'espace pros, les vidéos Instagram, la carte et toute
  la configuration fonctionnent à l'identique.

## Sections

1. **Accueil** : pitch, tarifs en ticket, composition photo.
2. **01 · Ateliers découverte** : tarifs, déroulé, 3 techniques, polaroids, réservation WhatsApp.
3. **02 · Savoir-faire** : producteur/vendeur, les 5 étapes de fabrication.
4. **03 · Vidéos Instagram** (photo de couverture, vidéo chargée au clic).
5. **04 · Pros & collaborations** : gros, mode, hôtels + formulaire WhatsApp ou e-mail.
6. **05 · Questions fréquentes** (accordéons, repris dans le balisage FAQPage).
7. **06 · Nous trouver** : contacts, itinéraire, carte Google Maps à la demande.

## Modifier le contenu

Tout le contenu qui change se trouve dans [`js/config.js`](js/config.js) :

| Pour changer… | Modifier |
| :--- | :--- |
| le numéro WhatsApp | `whatsapp` (chiffres seuls, avec 225) et `whatsappAffiche` |
| le compte Instagram | `instagram` |
| l'adresse e-mail | `email` |
| la position de l'atelier | `gps` (latitude,longitude), `plusCode` et `ficheGoogle` |
| le prix ou la durée des ateliers | `ateliers` (`adulte`, `enfant`, `duree`) ; le titre « 2 h 30 » de l'accueil est écrit dans `index.html` |
| les photos de la composition d'accueil | `hero` (`principale`, `polaroid`) |
| une technique d'atelier | la liste `techniques` |
| les vidéos et leur photo de couverture | la liste `videos` (`lien`, `photo`) |
| les photos du déroulé ou des polaroids | les listes `deroule` et `mosaique` |

Après une modification de `config.js`, `main.js` ou `style.css`, augmenter le numéro `?v=`
correspondant dans `index.html` (cache des navigateurs).

Les photos vont dans le dossier `img/` (format JPG, 1 400 px au maximum, sans données GPS).

Les polices Fraunces et Instrument Sans (licence libre SIL OFL) sont dans `fonts/` : le site
ne dépend pas de Google Fonts.

## Voir le site sur l'ordinateur

```bash
cd "Site vitrine J.COCO"
python -m http.server 5600
```

Puis ouvrir <http://127.0.0.1:5600>.

## Sécurité

- Les formulaires n'envoient rien à un serveur : ils ouvrent WhatsApp ou la messagerie du visiteur.
- Le fichier `_headers` contient les en-têtes de sécurité lus par Netlify. Tout nouveau service
  externe (vidéo, statistiques…) doit y être autorisé, sinon le navigateur le bloque.
- Ne jamais mettre de mot de passe ni de clé dans ces fichiers : tout le contenu du site est public.

## Mise en ligne

Hébergement prévu sur Netlify avec un nom de domaine (le site n'est pas publié sur
GitHub Pages). Une fois le domaine actif, ajouter dans `index.html` les balises
`<link rel="canonical">` et `og:url` avec l'adresse du site, et mettre l'adresse
complète de l'image dans `og:image` (par exemple `https://www.jcoco-batik.ci/img/accueil_atelier.jpg`).
