#!/usr/bin/env bash
# Error Ping 404 — toutes les interactions du jeu (portes, télé, coffre...).
# Les scripts du monde appellent ce fichier : action.sh <action> [arguments]

source "$(dirname "${BASH_SOURCE[0]}")/etat.sh"
source "$JEU_ROOT/lib/effets.sh"
source "$JEU_ROOT/lib/niveaux.sh"
source "$JEU_ROOT/lib/fins.sh"

# Avant toute action : la partie est-elle encore en cours ?
verifier_partie() {
    if [ "$(etat_get fini)" = "1" ]; then
        echo
        piste "La partie est terminée. Relance ./lancer.sh pour rejouer."
        exit 0
    fi
    if (( $(temps_restant) <= 0 )); then
        fin_ratee temps
        exit 0
    fi
}

# Pose une question : demander "texte"
demander() {
    local reponse
    read -r -p "$MARGE$COUL_PISTE$1$RESET " reponse
    printf '%s' "$reponse"
}

action_porte_service() {
    echo
    local code; code="$(demander "Le clavier attend un code :")"
    echo
    if verifier_code code0 "$code"; then
        succes "Un déclic. La porte de service s'ouvre."
        narrer "Derrière, une cabine d'ascenseur. Les portes se referment derrière toi."
        narrer "Le panneau compte de 0 à 99."
        [ -d "$(base_monde)/niveau1_ascenseur" ] || generer_niveau1 "$(base_monde)"
        etat_set niveau 1
        bandeau "NIVEAU 1 · L'ASCENSEUR"
        etat_set aller "$(base_monde)/niveau1_ascenseur"
        piste "(Tu entres dans l'ascenseur : dossier niveau1_ascenseur/)"
        accueil_niveau 1
    else
        echec "Le clavier bipe. Une étiquette : « Le code est sur votre ticket. »"
    fi
}

action_porte_coupe_feu() {
    echo
    local code; code="$(demander "Un clavier, à côté de la poignée. Code :")"
    echo
    if verifier_code code1 "$code"; then
        succes "La porte coupe-feu cède."
        narrer "Derrière, un couloir moquetté. Quelque part, une télévision grésille."
        [ -d "$(base_monde)/niveau2_couloir" ] || generer_niveau2 "$(base_monde)"
        etat_set niveau 2
        bandeau "NIVEAU 2 · LE COULOIR"
        etat_set aller "$(base_monde)/niveau2_couloir"
        piste "(Tu entres dans le couloir : dossier niveau2_couloir/)"
        accueil_niveau 2
    else
        echec "La poignée ne bouge pas."
    fi
}

action_television() {
    echo
    if brouillage_actif; then
        neige
        echo
        echec "Le signal est brouillé. Quelque chose, quelque part, émet en continu."
        return
    fi
    echo "$MARGE${BLEU}══════════════════════════════════════════════════════${RESET}"
    echo "$MARGE${GRAS}   CANAL 0  •  LE JOURNAL DE LA NUIT${RESET}"
    echo "$MARGE${BLEU}══════════════════════════════════════════════════════${RESET}"
    echo
    ecrire "$MARGE Météo des étages : néons stables, humidité élevée." "$CYAN"
    ecrire "$MARGE Trafic : le dernier train n'a pas de terminus." "$CYAN"
    ecrire "$MARGE Avis aux clients : les objets laissés dans les" "$CYAN"
    ecrire "$MARGE coffres seront conservés indéfiniment." "$CYAN"
    echo
    ecrire "$MARGE    >>> TIRAGE DE CE SOIR :  5  2  8  1  <<<" "$JAUNE$GRAS"
    echo
    ecrire "$MARGE Merci de votre patience. Votre attente est importante." "$CYAN"
    pause 1
    # Une ligne qui n'a rien à faire là : le mot de passe de la tablette
    echo
    echo "$MARGE${COUL_MYSTERE}      ▒▒░░ ~ ~ ~ ░░▒▒ ~ ~ ░▒▒░ ~ ~ ~ ▒░░▒${RESET}"
    ecrire "$MARGE         regarde-toi dans le MIROIR" "$COUL_MYSTERE$GRAS"
    echo "$MARGE${COUL_MYSTERE}      ▒░░▒ ~ ~ ░▒▒░ ~ ~ ~ ░░▒▒ ~ ~ ~ ▒▒░░${RESET}"
    echo
    echo "$MARGE${BLEU}══════════════════════════════════════════════════════${RESET}"
    echo "$MARGE${GRIS}                    Fin des programmes.${RESET}"
}

action_coffre() {
    local d; d="$(base_monde)/niveau2_couloir"
    echo
    if [ -f "$d/cle" ] || [ -f "$d/porte_metro/cle" ]; then
        narrer "Le coffre est ouvert. Il est vide."
        return
    fi
    local code; code="$(demander "Le coffre a un cadran à 4 chiffres. Code :")"
    echo
    if verifier_code coffre "$code"; then
        succes "Clic. Le coffre s'ouvre. Une clé tombe à tes pieds."
        piste "(Un fichier « cle » vient d'apparaître dans le couloir.)"
        echo "Une clé en laiton. L'étiquette dit : MÉTRO." > "$d/cle"
    else
        echec "Le cadran revient à zéro."
    fi
}

action_ouvrir() {
    local d; d="$(base_monde)/niveau2_couloir"
    echo
    if [ ! -f "$d/porte_metro/cle" ]; then
        echec "La porte est verrouillée. Il faudrait mettre une clé dans la serrure."
        return
    fi
    succes "La serrure cède."
    narrer "Un escalier mécanique à l'arrêt descend vers un quai. Une rame attend, portes ouvertes."
    [ -d "$(base_monde)/niveau3_metro" ] || generer_niveau3 "$(base_monde)"
    etat_set niveau 3
    bandeau "NIVEAU 3 · LE MÉTRO"
    etat_set aller "$(base_monde)/niveau3_metro"
    piste "(Tu descends sur le quai : dossier niveau3_metro/)"
    accueil_niveau 3
}

action_billet() {
    local lettre="$1" voie="${2:-}"
    echo
    if [ "$(empreinte "$lettre")" != "$(etat_get billet)" ]; then
        fin_ratee billet
        return
    fi
    if [ -z "$voie" ]; then
        piste "Quelle voie ? (exemple : ./billet$lettre.sh voie1)"
        return
    fi
    voie="$(basename "$voie")"
    if [ "$(empreinte "$voie")" = "$(etat_get voie)" ]; then
        fin_normale
    elif [ -f "$(base_monde)/niveau3_metro/voies/$voie" ]; then
        fin_ratee train
    else
        echec "Il n'y a pas de $voie ici."
    fi
}

action_allumer() {
    local d; d="$(base_monde)/niveau0_salle_attente/guichet/.tablette"
    echo
    if [ ! -f "$d/.batterie" ] && [ ! -f "$d/batterie" ]; then
        echec "L'écran reste noir. Le compartiment de la batterie est vide."
        return
    fi
    if [ "$(etat_get tablette)" != "1" ]; then
        mystere "L'écran s'allume, d'un blanc éclatant. Un champ de saisie clignote."
        echo
        local mdp; mdp="$(demander "Mot de passe :")"
        echo
        if ! verifier_code mdp "$mdp"; then
            echec "L'écran s'éteint."
            return
        fi
        etat_set tablette 1
    fi
    mystere "La tablette n'affiche qu'un mot :"
    echo
    echo "$MARGE              ${MAGENTA}${GRAS}E T I R E V${RESET}"
}

action_bouton() {
    local mot
    echo
    narrer "Un clavier apparaît sous le bouton."
    echo
    mot="$(demander ">")"
    echo
    if [ "$(normaliser "$mot")" = "verite" ]; then
        montee_404
        generer_etage_404
        pause 2
        echo
        ecrire "$MARGE━━━━━━━━  NIVEAU ? · ???  ━━━━━━━━" "$COUL_MYSTERE"
        etat_set aller "$(base_monde)/niveau1_ascenseur/.etage404"
        pause 1
    else
        narrer "Rien ne se passe."
    fi
}

# La montée vers l'étage secret : un compteur d'étages qui défile, puis se dérègle
# Un nombre de n chiffres tirés au hasard (le premier n'est jamais 0)
nombre_hasard() {
    local n="$1" i r
    r=$(( 1 + RANDOM % 9 ))
    for (( i = 1; i < n; i++ )); do r+=$(( RANDOM % 10 )); done
    printf '%s' "$r"
}

# Affiche le compteur d'étages sur une seule ligne qui se met à jour
afficher_etage() {
    printf '\r\e[K%s%s▲  ÉTAGE %s%s' "$MARGE" "$1" "$2" "$RESET"
}

# La montée vers l'étage secret : un compteur qui s'emballe, puis redescend sur 404
montee_404() {
    local e n i delai couleur
    # Arc-en-ciel progressif (palette 256 couleurs) : jaune, vert, cyan, bleu, violet, rose, rouge
    local arc=(226 190 154 118 82 46 47 48 49 50 51 45 39 33 27 21 57 93 129 165 201 200 199 198 197 196)
    fondu_noir
    mystere "Le bouton s'allume. Les portes se referment."
    pause 1
    narrer "L'ascenseur se met à monter. La musique d'attente s'arrête net."
    echo
    for e in 95 96 97 98 99; do
        afficher_etage "$GRIS" "$e"
        sleep 0.6
    done
    echo
    pause 0.8
    narrer "Il n'y a plus de boutons au-dessus du 99... et pourtant, l'ascenseur ne ralentit pas."
    echo
    for e in 100 101 102 103 104 105 106; do
        afficher_etage "$JAUNE" "$e"
        sleep 0.35
    done
    # L'ascenseur s'emballe : de plus en plus de chiffres, de plus en plus vite, toutes les couleurs
    for (( n = 3; n <= 45; n++ )); do
        i=$(( (n - 3) * (${#arc[@]} - 1) / 42 ))
        couleur=$'\e[38;5;'"${arc[i]}"'m'
        afficher_etage "$couleur" "$(nombre_hasard "$n")"
        delai=$(( 220 - n * 5 )); (( delai < 20 )) && delai=20
        sleep "0.$(printf '%03d' "$delai")"
    done
    # Puis il redescend, en rouge, de plus en plus lentement
    for (( n = 44; n >= 3; n -= 2 )); do
        afficher_etage "$ROUGE" "$(nombre_hasard "$n")"
        delai=$(( 25 + (44 - n) * 6 ))
        sleep "0.$(printf '%03d' "$delai")"
    done
    for e in "?0?" "4?4" "40?"; do
        afficher_etage "$ROUGE" "$e"
        sleep 0.35
    done
    afficher_etage "$ROUGE$GRAS" "404"
    echo
    printf '\a'
    pause 1
    echo
    narrer "Le néon de la cabine grésille. Puis s'éteint."
    pause 1.5
    ecrire "${MARGE}Ding." "$JAUNE"
    pause 1
    mystere "Les portes s'ouvrent sur un étage qui n'est pas sur le panneau."
}

action_verite() {
    fin_secrete
}

# ---------------------------------------------------------------- Aiguillage
action="${1:-}"
shift || true
verifier_partie
case "$action" in
    porte_service|porte_coupe_feu|television|coffre|ouvrir|billet|allumer|bouton|verite)
        "action_$action" "$@" ;;
    *)
        echo; narrer "Rien ne se passe." ;;
esac
