# 🧵 J.COCO Atelier Batik – Application mobile de gestion

Projet réalisé dans le cadre du module **Atelier de Génie Logiciel** (domaine n°28 : industrie textile), Licence 3 Génie Logiciel, **Institut Ivoirien de Technologie (IIT)**.

**Auteur :** Touré Lamine · **Année académique :** 2026-2027

---

## Sommaire

1. [Présentation de l'entreprise](#1-présentation-de-lentreprise)
2. [Présentation du projet](#2-présentation-du-projet)
3. [Modélisation & Diagrammes UML](#3-modélisation--diagrammes-uml)
   - [3.1 Diagramme des cas d'utilisation](#31-diagramme-des-cas-dutilisation)
   - [3.2 Diagramme de classes](#32-diagramme-de-classes)
   - [3.3 Diagramme d'activité global](#33-diagramme-dactivité-global)
   - [3.4 Diagrammes de séquence](#34-diagrammes-de-séquence)

---

# 1. Présentation de l'entreprise

## 1.1 Identité

| Rubrique | Information |
| :--- | :--- |
| Nom de la structure | J.COCO Atelier Batik (CI) |
| Secteur d'activité | Industrie textile, artisanat d'art et confection semi-industrielle |
| Localisation | Centre Artisanal de Grand-Bassam, Côte d'Ivoire |
| Canaux de vente | Modèle hybride : vente en gros (grossistes) et vente directe (au détail) |
| Partenariats | Collaborations avec des structures et maisons de mode professionnelles ; ambition de développer ces partenariats |

## 1.2 Vision et positionnement

J.COCO se distingue par une double identité sur le marché artisanal à Bassam. Le promoteur souhaite que sa structure soit pleinement reconnue à la fois comme :

1. **Un producteur** : un atelier technique maîtrisant la teinture artisanale et semi-industrielle (technique du batik).
2. **Un vendeur** : un distributeur textile capable de fournir le marché local et les créateurs de mode.

## 1.3 Processus opérationnel et cycle de production

- **Approvisionnement :** la matière première principale (tissu brut en coton ou pagne blanc) provient d'**Uniwax**, leader industriel national.
- **Activité technique :** l'atelier applique la cire chaude, trace les motifs et réalise des bains de teinture successifs pour créer des pièces uniques ou des séries.
- **Standard du marché :** la production est calibrée sur le format **4 yards**, taille de coupe la plus demandée et la plus vendue de l'atelier.
- **Saisonnalité :** l'activité est fortement cyclique ; le pic de production se concentre sur la saison de **janvier à juin**.

## 1.4 Problématiques de l'entreprise

L'analyse de l'activité de J.COCO met en évidence quatre difficultés organisationnelles.

### 1. Les ruptures de stock récurrentes (problème principal)

L'atelier subit des interruptions de production et des pertes de ventes à cause d'une mauvaise visibilité sur ses stocks. Les ruptures concernent deux niveaux :

- **En amont (intrants) :** manque de réactivité sur l'achat des tissus blancs chez Uniwax et des consommables de teinture (cires, pigments).
- **En aval (produits finis) :** difficulté à satisfaire la demande immédiate sur le format phare de 4 yards, faute d'alerte de seuil critique.

### 2. La complexité de la gestion hybride et des tarifs

Le client doit jongler manuellement entre les commandes des grossistes, les ventes au détail et les réservations des structures de mode. Sans outil centralisé, l'application des grilles tarifaires différenciées et le suivi des stocks promis aux partenaires peuvent générer des erreurs.

### 3. La pression logistique saisonnière (janvier à juin)

Pendant la haute saison, le volume de tissu à traiter augmente fortement. Sans suivi des étapes de teinture (cirage, bain, séchage), l'atelier peine à planifier sa charge de travail, ce qui met en risque les délais de livraison des collections des structures de mode partenaires.

### 4. Le déficit de visibilité statistique

Pour asseoir sa notoriété de « producteur-vendeur », l'entreprise manque de données chiffrées centralisées. Elle ne peut pas mesurer précisément la part de sa production absorbée par les grossistes par rapport au détail, ni évaluer la performance de son atelier à l'issue de la haute saison.

---

# 2. Présentation du projet

## 2.1 Contexte et périmètre

Le client ne dispose pas d'ordinateur : la gestion de l'atelier doit se faire entièrement **sur smartphone**. Il souhaite aussi gagner en visibilité et recevoir plus de demandes de collaboration, au-delà de ses collaborations actuelles avec des groupes de dames de l'église.

Le projet comprend deux parties distinctes, étroitement liées :

| Partie | Description |
| :--- | :--- |
| **Application mobile de gestion** (Flutter) | Cœur du projet. Réservée à l'équipe de l'atelier, elle fonctionne **hors ligne, sur le téléphone**, sans serveur. |
| **Site web vitrine** | Site de présentation simple, modifié **à la demande du client**. Il n'est pas alimenté par l'application. Son déploiement est une partie tierce, séparée de l'application, qui y renvoie par un lien. |

## 2.2 Objectifs

1. Réduire les ruptures de stock (tissu Uniwax, intrants de teinture, pièces finies en 4 yards).
2. Suivre la production de teinture, en particulier de janvier à juin.
3. Enregistrer les ventes en gros et au détail, avec le tarif correspondant.
4. Augmenter la visibilité de l'atelier grâce à un site vitrine et faciliter les demandes de collaboration.

## 2.3 Besoins exprimés par le client

| Thème | Besoin |
| :--- | :--- |
| Matériel | Pas d'ordinateur portable : solution mobile |
| Positionnement | Être connu en tant que producteur et vendeur |
| Visibilité | Plus de visibilité et plus de demandes de collaboration, au-delà des collaborations actuelles |
| Canaux de vente | Grossistes et vente au détail |
| Produit phare | Format 4 yards, taille la plus demandée |
| Fournisseur | Tissu acheté chez Uniwax |
| Production | Teinture ; saison de janvier à juin |
| Partenariats | Ambition de collaborer avec des structures de mode |
| Problème principal | Les ruptures de stock |
| Déploiement | Possibilité de déployer l'application |

> Les fonctionnalités, rôles et choix techniques ci-dessous sont des propositions de l'auteur, présentées dans la maquette de l'application.

## 2.4 Fonctionnalités de l'application mobile

### Accès sécurisé de l'équipe
- Écran de démarrage, puis connexion par **code PIN à 4 chiffres** et choix du profil (responsable ou artisan).
- **Inscription d'un nouvel artisan** (nom, WhatsApp, spécialité, PIN), validée par le responsable.
- **Récupération du PIN** hors ligne : clé de secours ou questions secrètes, avec limite de tentatives.

### Stocks et alertes anti-rupture
- Deux vues : **matières premières** (tissu brut Uniwax, cires, pigments) et **produits finis** (format 4 yards).
- Seuil d'alerte par article ; état du stock (confortable, seuil bas, rupture).
- Enregistrement de l'entrée d'un rouleau (métrage en yards, fournisseur), avec scan de QR code.
- **Alertes de rupture** sur le tableau de bord et notifications sur le téléphone.

### Suivi de l'atelier et de la production
- **Pipeline en 5 étapes** par lot : `Prépa` → `Cirage` → `Cuves (teinture)` → `Séchage` → `Fini`.
- Suivi des lots en cours (motif, responsable, commande associée) et passage à l'étape suivante.
- **Matières par lot** : le tissu est calculé selon la taille, les matières sont retirées du stock au lancement.
- **Contrôle qualité** en finition : pièces conformes (ajoutées au stock), à reprendre (retour en cuve) ou au rebut, avec les défauts constatés.
- **Mouvements de stock** : réceptions, lots, ventes et corrections sont datés et conservés.
- **Cuves de teinture** : état, niveau du bain, température, date du relevé et lots en cours.
- **Date prévue** facultative pour chaque lot ; les lots en retard sont signalés.
- **Planning de la saison (janvier à juin)** : objectif de pièces par mois, avancement et tissu à prévoir.
- **Notification de stock bas** dès qu'une matière ou une pièce passe sous son seuil.

### Ventes et partenaires
- **Caisse et ventes directes** : choix de la longueur (2, 4 ou 6 yards, rouleau), de la pièce et de la quantité.
- **Tarif gros et tarif détail**, avec une remise dégressive proposée (à valider avec le client).
- **Paiement en espèces** : calcul de la monnaie à rendre.
- **Paiement Wave, Orange Money ou Moov Money** : la référence est lue dans le SMS de confirmation collé par le gérant et le montant est comparé. Une référence déjà utilisée est refusée ; sans référence, le paiement reste « à vérifier ».
- **Reçus numérotés** (ventes et ateliers clients) : remise, référence et monnaie, envoi en PDF ou sur WhatsApp, consultables à tout moment.
- **Décrémentation automatique du stock** à chaque vente.
- **Commandes et partenaires** : suivi des demandes des structures de mode, avec réponse directe par WhatsApp.
- Recette du jour, répartition grossistes et détail.

### Tableau de bord
- Alertes anti-rupture, lots en cours, pièces prêtes, commandes et partenaires, atelier découverte à venir.
- Actions rapides : nouveau lot, vente rapide.

### Lien vers le site web
- Menu profil : « Site de l'atelier » ouvre le site vitrine dans le navigateur.

## 2.5 Site web vitrine

Site de présentation, modifié à la demande du client. Contenu proposé :

- présentation de l'atelier et de son double statut de producteur et de vendeur ;
- galerie de photos des réalisations ;
- information sur les ateliers ;
- **contact WhatsApp** de J.COCO atelier Batik, utilisé aussi pour les rendez-vous, les commandes en gros et les demandes de collaboration.

## 2.6 Acteurs et droits

| Acteur | Accès |
| :--- | :--- |
| **Responsable de l'atelier** | Accès complet à l'application ; valide l'inscription des artisans |
| **Artisan** (cuves, cirage, stocks, apprenti) | Accès à l'application selon sa spécialité |
| **Visiteur / client potentiel / partenaire** | Site vitrine uniquement ; contact par WhatsApp |

## 2.7 Choix techniques

- **Application :** Flutter, Android en priorité.
- **Données :** stockage local SQLite (9 tables, schéma version 6), sans serveur.
- **Notifications :** alertes de rupture locales, calculées sur le téléphone.
- **Sécurité :** PIN et clés chiffrés dans l'espace sécurisé du téléphone (Keystore / Keychain).
- **Sauvegarde :** export et restauration de toutes les données et des photos dans un fichier, sans le code PIN.
- **Paiements :** contrôle du SMS de confirmation, sans liaison avec Wave, Orange Money ou Moov Money. Une confirmation automatique demande un serveur et des accès marchands.
- **Reçus :** PDF de 80 mm de large, créés sur le téléphone sans Internet.
- **Site vitrine :** site simple, hébergé séparément (nom de domaine à définir).

## 2.8 Livrables

- [x] Cahier des charges (v1.0, à mettre à jour en v1.1)
- [x] Maquette de l'application (Google Stitch)
- [x] Diagrammes  (UML)
- [x] Maqquette Figma
- [x] Prototype de l'application Flutter (JCOCO Management APP)
- [x] Site vitrine
- [x] [Documentation](Documentation/Documentation_JCOCO.docx) : guide d'utilisation, technique, tests
- [x] [Présentation du projet](Présentation/JCOCO_Presentation_Projet.pptx)

---

# 3. Modélisation & Diagrammes UML

Les diagrammes ci-dessous décrivent l'application telle qu'elle est codée (version de décembre 2026). Les fichiers sources modifiables (draw.io) sont rangés dans le dossier [`Modélisation/`](Modélisation/).

| Diagramme | Fichier draw.io |
| :--- | :--- |
| Cas d'utilisation | [`cas-utilisation.drawio`](Modélisation/cas-utilisation.drawio) |
| Classes | [`classes.drawio`](Modélisation/classes.drawio) |
| Activité globale | [`diagramme_activite.drawio`](Modélisation/diagramme_activite.drawio) |
| Séquence : caisse | [`sequence-caisse.drawio`](Modélisation/sequence-caisse.drawio) |
| Séquence : connexion sécurisée | [`sequence-connexion.drawio`](Modélisation/sequence-connexion.drawio) |
| Séquence : production | [`sequence-production.drawio`](Modélisation/sequence-production.drawio) |
| Séquence : stocks et alertes | [`sequence-stocks.drawio`](Modélisation/sequence-stocks.drawio) |
| Séquence : ateliers clients | [`sequence-ateliers-clients.drawio`](Modélisation/sequence-ateliers-clients.drawio) |
| Séquence : sauvegarde et restauration | [`sequence-sauvegarde.drawio`](Modélisation/sequence-sauvegarde.drawio) |

---

## 3.1 Diagramme des cas d'utilisation

```mermaid
flowchart LR
    Gerant(("👤 Gérant"))
    Client(("👤 Client / touriste"))
    Mobile(("🏦 Wave / Orange Money"))

    subgraph System["Application J.COCO Atelier"]
        subgraph P0["Accès & sécurité"]
            UC01["S'inscrire (compte gérant)"]
            UC02["Se connecter (PIN ou mot de passe)"]
            UC03["Se connecter par empreinte"]
            UC04["Récupérer l'accès (question secrète)"]
            UC05["Changer le code PIN"]
        end

        subgraph P1["Stocks & catalogue"]
            UC10["Consulter les stocks"]
            UC11["Gérer le catalogue des pièces (photo, prix, seuil)"]
            UC12["Gérer les matières premières"]
            UC13["Enregistrer une réception"]
            UC14["Être alerté d'une rupture"]
        end

        subgraph P2["Production"]
            UC20["Lancer un lot"]
            UC21["Faire avancer un lot d'étape"]
        end

        subgraph P3["Ateliers clients"]
            UC30["Planifier un atelier"]
            UC31["Préparer le matériel"]
            UC32["Programmer les rappels"]
            UC33["Établir la facture"]
            UC34["Contacter le client sur WhatsApp"]
        end

        subgraph P4["Caisse"]
            UC40["Enregistrer une vente"]
            UC41["Appliquer le tarif gros (-25 %)"]
            UC42["Encaisser (espèces / Wave / Orange Money)"]
            UC43["Décrémenter le stock"]
            UC44["Envoyer le reçu (PDF / WhatsApp)"]
        end

        subgraph P5["Pilotage & données"]
            UC50["Consulter le tableau de bord"]
            UC51["Consulter les statistiques"]
            UC52["Sauvegarder / restaurer les données"]
            UC53["Suivre un tutoriel"]
        end
    end

    Gerant --- UC01 & UC02 & UC03 & UC04 & UC05
    Gerant --- UC10 & UC11 & UC12 & UC13
    Gerant --- UC20 & UC21
    Gerant --- UC30 & UC31 & UC32 & UC33
    Gerant --- UC40
    Gerant --- UC50 & UC51 & UC52 & UC53

    UC14 -.->|«extend»| UC10
    UC13 -.->|«extend»| UC14
    UC40 -.->|«include»| UC42
    UC40 -.->|«include»| UC43
    UC41 -.->|«extend»| UC40
    UC44 -.->|«extend»| UC40
    UC34 -.->|«extend»| UC30

    UC42 --- Mobile
    UC34 --- Client
    UC44 --- Client
```

---

## 3.2 Diagramme de classes

```mermaid
classDiagram
    direction TB

    class AppState {
        <<état central>>
        +List~PieceBatik~ pieces
        +List~MatierePremiere~ matieres
        +List~LotAtelier~ lots
        +List~CuveTeinture~ cuves
        +List~MouvementStock~ mouvements
        +Map~String, int~ objectifs
        +List~ReservationAtelier~ reservations
        +List~Vente~ ventes
        +List~LignePanier~ panier
        +String tarifRegime
        +Set~String~ tutosVus
        +brancherDepot(depot) void
        +enregistrerPiece(p) void
        +enregistrerMatiere(m) void
        +enregistrerReception(m, quantite) void
        +lancerLot(piece, pieces, artisan, consommations) LotAtelier
        +planifierLot(lot, prevu) void
        +affecterCuve(lot, cuve) void
        +controlerLot(lot, controle, piece) void
        +validerEtape(lot) String
        +ajouterAuPanier(piece) void
        +enregistrerVente(mode, client, reference, especesRecues) Vente
        +enregistrerReservation(r) int
        +marquerTutoVu(id) void
    }

    class PieceBatik {
        +String id
        +String nom
        +String motif
        +String longueur
        +int stock
        +int prixUnitaire
        +String imageUri
        +int seuilAlerte
        +enAlerte() bool
        +etatStock() String
    }

    class MatierePremiere {
        +String id
        +String nom
        +String unite
        +double quantite
        +double seuil
        +String fournisseur
        +String categorie
        +ratio() double
        +etat() String
    }

    class LotAtelier {
        +String id
        +String motif
        +String artisan
        +String longueur
        +int pieces
        +int etape
        +String cuve
        +DateTime prevu
        +enRetard() bool
        +List~ConsommationLot~ consommations
        +List~ControleQualite~ controles
    }

    class ConsommationLot {
        +String matiereId
        +double quantite
    }

    class ControleQualite {
        +DateTime date
        +int conformes
        +int reprises
        +int rebuts
        +List~String~ defauts
    }

    class CuveTeinture {
        +String id
        +String nom
        +String etat
        +int niveau
        +int temperature
        +DateTime releve
    }

    class MouvementStock {
        +DateTime date
        +String type
        +String articleId
        +double quantite
        +String motif
    }

    class LignePanier {
        +int quantite
        +total() int
    }

    class Vente {
        +String id
        +DateTime date
        +int total
        +String mode
        +String regime
        +String telephoneClient
        +String nomClient
        +String numero
        +String reference
        +int especesRecues
        +aVerifier() bool
        +nombrePieces() int
    }

    class LigneVente {
        +String pieceId
        +String libelle
        +int quantite
        +int prixUnitaire
        +total() int
    }

    class ReservationAtelier {
        +String client
        +String telephone
        +DateTime debut
        +int adultes
        +int enfants
        +participants() int
        +StatutReservation statut
        +Set~Rappel~ rappels
        +int acompte
        +int remisePourcent
        +String referencePaiement
        +DateTime datePaiement
        +total() int
        +resteAPayer() int
    }

    class FormuleAtelier {
        +String id
        +String nom
        +String description
    }

    class TarifAtelier {
        +int adulte = 10000
        +int enfant = 5000
        +Duration duree
        +total(adultes, enfants) int
    }

    class Recu {
        +String numero
        +int total
        +String reference
        +StatutRecu statut
        +remise() int
        +monnaie() int
    }

    class StatutRecu {
        <<enumeration>>
        paye
        aVerifier
        resteAPayer
    }

    class LigneFacture {
        +String libelle
        +int montant
    }

    class StatutReservation {
        <<enumeration>>
        demandee
        confirmee
        terminee
        annulee
    }

    class Rappel {
        <<enumeration>>
        veilleAuSoir
        deuxHeuresAvant
        matinMeme
    }

    class DepotAtelier {
        <<SQLite>>
        +sauverPiece(ligne) void
        +sauverMatiereComplete(ligne) void
        +sauverLots(lots) void
        +sauverReservation(r) void
        +enregistrerVente(v) void
        +chargerVentes() List~Vente~
    }

    class CompteService {
        <<coffre sécurisé>>
        +inscrire(...) void
        +verifierPin(pin) ResultatVerification
        +verifierReponse(reponse) ResultatVerification
        +reinitialiser(nouveauPin) void
        +definirBiometrie(active) void
    }

    class SauvegardeService {
        +exporterJson(db) String
        +restaurerJson(db, contenu) void
    }

    AppState "1" o-- "*" PieceBatik
    AppState "1" o-- "*" MatierePremiere
    AppState "1" o-- "*" LotAtelier
    AppState "1" o-- "*" MouvementStock
    AppState "1" o-- "*" CuveTeinture
    LotAtelier "*" ..> "0..1" CuveTeinture : cuve
    LotAtelier "1" *-- "*" ConsommationLot
    LotAtelier "1" *-- "*" ControleQualite
    LotAtelier "*" ..> "1" PieceBatik : pieceId
    AppState "1" o-- "*" ReservationAtelier
    AppState "1" o-- "*" Vente
    AppState "1" *-- "*" LignePanier : panier
    LignePanier "*" --> "1" PieceBatik
    Vente "1" *-- "1..*" LigneVente : contient
    LigneVente "*" ..> "1" PieceBatik : pieceId
    Recu ..> Vente : présente
    Recu ..> ReservationAtelier : présente
    Recu ..> StatutRecu
    ReservationAtelier "*" --> "1" FormuleAtelier
    ReservationAtelier ..> TarifAtelier : calcule le prix
    ReservationAtelier "1" *-- "*" LigneFacture : suppléments
    ReservationAtelier ..> StatutReservation
    ReservationAtelier ..> Rappel
    AppState --> DepotAtelier : persiste
    SauvegardeService ..> DepotAtelier : exporte / restaure
```

---

## 3.3 Diagramme d'activité global

```mermaid
flowchart TD
    Start((● Début)) --> A0{"Compte gérant existant ?"}
    A0 -- Non --> A1["S'inscrire : nom, WhatsApp, PIN, mot de passe, question secrète"]
    A1 --> A2
    A0 -- Oui --> A2{"Mode de connexion"}
    A2 -- Empreinte activée --> A3["Poser le doigt sur le capteur"]
    A2 -- Code --> A4["Saisir le PIN ou le mot de passe"]
    A4 --> A5{"Code correct ?"}
    A5 -- Non, 5 échecs --> A6["Accès bloqué 1 minute"]
    A6 --> A4
    A5 -- Oubli --> A7["Répondre à la question secrète, choisir un nouveau code"]
    A7 --> A4
    A3 --> A8
    A5 -- Oui --> A8["Tableau de bord : résumé du jour, alertes, production"]

    A8 --> F{"Activité"}

    subgraph Stocks["Stocks & catalogue"]
        F -- Stocks --> S1["Consulter matières et pièces"]
        S1 --> S2{"Sous le seuil ?"}
        S2 -- Oui --> S3["Alerte sur le tableau de bord"]
        S3 --> S4["Enregistrer une réception ou lancer un lot"]
        S2 -- Non --> S5["Modifier le catalogue (photo, prix, seuil)"]
    end

    subgraph Production["Production"]
        F -- Atelier --> P1["Lancer un lot (motif, artisan, métrage)"]
        P1 --> P2["Prépa ➔ Cirage ➔ Cuves ➔ Séchage ➔ Finition"]
        P2 --> P3{"Finition validée ?"}
        P3 -- Non --> P2
        P3 -- Oui --> P4["Lot retiré du pipeline"]
    end

    subgraph Clients["Ateliers clients"]
        F -- Ateliers clients --> C1["Planifier la réservation (date, adultes, enfants, formule)"]
        C1 --> C2["Programmer les rappels, préparer le matériel"]
        C2 --> C3["Établir la facture, encaisser, émettre le reçu"]
    end

    subgraph Caisse["Caisse"]
        F -- Ventes --> V1["Choisir le tarif (détail / gros)"]
        V1 --> V2["Ajouter les pièces au panier"]
        V2 --> V3{"Mode de paiement"}
        V3 -- Espèces --> V5["Enregistrer la vente"]
        V3 -- Wave / Orange Money / Moov --> V4["Lien Wave ou code USSD, puis référence du SMS"]
        V4 -- Référence valide --> V5
        V4 -- Sans référence --> V8["Paiement à vérifier"]
        V8 --> V5
        V5 --> V6["Stock décrémenté et vente sauvegardée"]
        V6 --> V7["Reçu numéroté, envoyé en PDF ou sur WhatsApp (optionnel)"]
    end

    S4 --> Fin
    S5 --> Fin
    P4 --> Fin
    C3 --> Fin
    V7 --> Fin
    F -- Profil --> D1["Statistiques, sauvegarde, tutoriels"]
    D1 --> Fin((◎ Fin))
```

---

## 3.4 Diagrammes de séquence

### 3.4.1 Caisse & ventes directes
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant C as Écran Caisse
    participant E as AppState
    participant P as Wave / Orange Money / Moov
    participant D as DepotAtelier (SQLite)
    participant W as WhatsApp / partage

    G->>C: Choisit le tarif (détail / gros)
    G->>C: Touche « + » sur les pièces
    C->>E: ajouterAuPanier(piece)
    E-->>C: Total (-25 % si gros dès 3 pièces)
    G->>C: Encaisser et choisit le mode
    alt Wave, Orange Money ou Moov Money
        C->>P: Affiche le QR code Wave ou les étapes du paiement
        P-->>G: SMS de confirmation sur le téléphone de l'atelier
        G->>C: Colle le SMS ou tape la référence
        C->>C: Compare le montant
        C->>E: recuAvecReference(reference)
        E-->>C: Référence libre ou déjà utilisée
    end
    C->>E: enregistrerVente(mode, client, reference, especesRecues)
    E->>E: Décrémente le stock des pièces
    E->>D: enregistrerVente(v) et sauverStockPiece()
    E-->>C: Reçu numéroté (payé ou à vérifier)
    opt Envoi au client
        C->>W: Reçu en PDF ou en texte
    end
```

### 3.4.2 Connexion sécurisée
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant A as Écran de connexion
    participant B as BiometrieService
    participant S as CompteService
    participant K as Coffre sécurisé (Keystore)

    alt Empreinte activée
        A->>B: authentifier()
        B-->>A: Empreinte reconnue
    else Code PIN ou mot de passe
        G->>A: Saisit son code
        A->>S: verifierPin(pin)
        S->>K: Lit l'empreinte PBKDF2 du code
        alt Code correct
            S-->>A: succès (compteur remis à zéro)
        else Code erroné
            S-->>A: échec, essais restants
            opt 5 échecs
                S-->>A: Accès bloqué 1 minute
            end
        end
    end
    opt Code oublié
        G->>A: « PIN / mot de passe oublié ? »
        A->>S: verifierReponse(reponse)
        S-->>A: Réponse correcte
        G->>A: Nouveau code
        A->>S: reinitialiser(nouveauPin)
        S->>K: Enregistre le nouveau code chiffré
    end
    A-->>G: Ouverture du tableau de bord
```

### 3.4.3 Production : lancer et faire avancer un lot
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant AT as Écran Atelier
    participant E as AppState
    participant D as DepotAtelier (SQLite)

    G->>AT: « + Nouveau lot » : pièce et taille, nombre, matières, artisan
    AT->>E: lancerLot(piece, pieces, artisan, consommations)
    E->>D: Matières retirées du stock + mouvements
    opt Stock passé sous le seuil
        E-->>G: Notification « Stock bas »
    end
    E->>D: sauverLots()
    E-->>AT: Lot créé à l'étape 1 (Prépa)
    loop Pour chaque étape (Cirage, Cuves, Séchage, Finition)
        G->>AT: Valide l'étape du lot
        AT->>E: validerEtape(lot)
        E->>D: sauverLots()
        E-->>AT: Lot passé à l'étape suivante
    end
    G->>AT: « Contrôler » : conformes, à reprendre, rebut, défauts
    AT->>E: controlerLot(lot, controle, piece)
    E->>D: Pièces conformes ajoutées au stock + mouvement
    alt Pièces à reprendre
        E-->>AT: Le lot repart en cuve avec ces pièces
    else Aucune reprise
        E-->>AT: Lot terminé, gardé dans l'historique
    end
```

### 3.4.4 Stocks & alertes anti-rupture
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant TB as Tableau de bord
    participant E as AppState
    participant M as MatierePremiere / PieceBatik
    participant D as DepotAtelier (SQLite)

    TB->>E: Lit matières et pièces
    E->>M: etat() / enAlerte()
    alt Sous le seuil de sécurité
        M-->>TB: Carte d'alerte (critique, urgent, surveillance)
        G->>TB: « Réceptionner »
        TB->>E: enregistrerReception(matiere, quantite)
        E->>D: sauverMatiere(id, quantite)
        E-->>TB: Alerte retirée si le seuil est dépassé
    else Au-dessus du seuil
        M-->>TB: « Tout est OK »
    end
```

### 3.4.5 Ateliers clients : réservation et rappels
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant AC as Écran Ateliers clients
    participant E as AppState
    participant R as RappelsService
    participant N as Notifications Android
    participant W as WhatsApp
    actor C as Client

    G->>AC: « Nouvel atelier » : client, date, adultes, enfants, formule
    AC->>E: enregistrerReservation(r)
    E->>R: programmer(r)
    R->>N: Planifie les rappels (veille, matin, 2 h avant)
    opt Confirmation au client
        AC->>W: Message pré-rempli (formule, date, heure)
        W-->>C: Confirmation de l'atelier
    end
    N-->>G: Rappel avant l'arrivée du groupe
    G->>AC: Coche le matériel préparé, encaisse le solde
    AC->>E: majReservation(r)
    opt Facture ou reçu au client
        AC->>W: PDF ou texte (numéro, total, référence, reste à payer)
        W-->>C: Document reçu
    end
```

### 3.4.6 Sauvegarde & restauration
```mermaid
sequenceDiagram
    autonumber
    actor G as Gérant
    participant F as Feuille Sauvegarde
    participant S as SauvegardeService
    participant D as DepotAtelier (SQLite)
    participant P as Partage (WhatsApp / Drive)

    G->>F: « Sauvegarder et partager »
    F->>S: exporterEtPartager()
    S->>D: Lit toutes les tables et les photos
    S->>P: Fichier .jcoco (sans le code PIN)
    S->>D: Date de la dernière sauvegarde
    Note over G,P: Sur un nouveau téléphone
    G->>F: « Restaurer depuis un fichier »
    F->>S: lireResume(contenu)
    S-->>F: Pièces, ventes, ateliers, photos
    G->>F: Confirme le remplacement
    F->>S: restaurer(contenu)
    S->>D: Remplace les tables (transaction) et réécrit les photos
    S-->>F: Données rechargées
```

---

LIEN DE LA MAQUETTE FIGMA:
(https://www.figma.com/design/iIXCN4j3ygmRA6B2eDSrCj/Dynamic-J-COCO-APP?m=auto&t=QSytUqpfnUrbucIh-6)

**Touré Lamine** – Licence 3 Génie Logiciel, Institut Ivoirien de Technologie (IIT)
