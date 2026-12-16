#!/usr/bin/env bash
# Error Ping 404 — génération des niveaux.
# Chaque niveau n'est créé qu'une fois le précédent résolu : impossible de
# tricher avec un simple cd vers la suite.

# Crée un petit script qui délègue à lib/action.sh : creer_action fichier action [executable]
creer_action() {
    local fichier="$1" action="$2" executable="${3:-oui}" entete="${4:-}"
    {
        echo '#!/usr/bin/env bash'
        [ -n "$entete" ] && echo "$entete"
        echo "exec bash \"$JEU_ROOT/lib/action.sh\" $action \"\$@\""
    } > "$fichier"
    if [ "$executable" = "oui" ]; then chmod 755 "$fichier"; else chmod 644 "$fichier"; fi
}

# ---------------------------------------------------------------- Accueil des niveaux
# Rappel des réflexes à l'arrivée dans un lieu : accueil_niveau 0|1|2|3
accueil_niveau() {
    echo
    case "$1" in
        0)   piste "Pour commencer : ls et cat regarder_autour.txt." ;;
        1|2|3) piste "Mêmes réflexes : ls, ls -a et cat regarder_autour.txt." ;;
    esac
}

# ---------------------------------------------------------------- Niveau 0
generer_niveau0() {
    local base="$1" d="$1/niveau0_salle_attente"
    local n f h appel i nb_fenetres speciale
    n="$(etat_get appel)"       # nombre de chaises = numéro appelé (une par itération passée)
    f="$(alea 5 9)"             # chiffre caché derrière une fausse fenêtre
    h="$(etat_get heure)"       # heure du lancement
    appel="$(etat_get appel)"   # numéro appelé (17)
    etat_set code0 "$(empreinte "$(( n + f + h ))$appel")"

    mkdir -p "$d/chaises" "$d/fenetres" "$d/guichet/.tablette" "$d/poubelle"

    cat > "$d/regarder_autour.txt" <<EOF
Une salle d'attente silencieuse. Seul le tic-tac de l'horloge brise le silence.

Vous voyez :
  - des rangées de chaises en plastique, toutes vides         (chaises/)
  - de grandes fenêtres sur un ciel trop bleu pour être vrai  (fenetres/)
  - une horloge murale qui fait tic, tac                      (horloge.txt)
  - un écran d'appel au-dessus d'un guichet désert            (ecran_appel.txt, guichet/)
  - une poubelle qui déborde près de l'entrée                 (poubelle/)
  - au fond, une porte de service à code                      (porte_service.sh)

Sur la vitre du guichet, quelqu'un a écrit au feutre : ${ROUGE}${GRAS}TOUT EST COMPTÉ ICI.${RESET}
${CYAN}→ Au mur, un guide est affiché. Les nouveaux patients feraient bien de le lire (guide_patient.txt)${RESET}
EOF
    cat > "$d/guide_patient.txt" <<'EOF'
        GUIDE DU PATIENT — SALLE D'ATTENTE

  1. VOTRE NUMÉRO
     Chaque patient reçoit un numéro, affiché sur l'écran d'appel.
     Retenez-le bien : il vous suivra tout au long de votre parcours.

  2. SE DÉPLACER
     Pour vous approcher d'un élément de la salle (les chaises, les
     fenêtres, le guichet, la poubelle) : cd suivi de son nom.
     Pour revenir au milieu de la salle : cd ..

  3. LIRE
     Les papiers, écrans et inscriptions se lisent avec cat.
     Pour voir ce qui se trouve autour de vous : ls

  4. INDICES INVISIBLES
     Certains indices sont invisibles à l'œil nu : leur nom commence
     par un point, et ls ne les montre pas. Des lunettes à infrarouge
     sont à la disposition des patients : ls -a
     Pensez à les porter partout où vous allez.

  5. PORTE DE SERVICE
     Elle s'ouvre avec ./porte_service.sh, à condition d'en connaître
     le code. Un ticket a été déchiré en trois indices et dispersé
     dans la salle. Réunis, ils expliquent comment le calculer.

                                                    La Direction
EOF
    echo "NUMÉRO APPELÉ : $appel" > "$d/ecran_appel.txt"
    echo "Tic. Tac. Les aiguilles tournent, mais reviennent toujours sur $h h." > "$d/horloge.txt"

    for (( i = 1; i <= n; i++ )); do
        echo "Une chaise vide. Tu as l'étrange impression de t'y être déjà assis." > "$d/chaises/$(printf 'chaise%02d' "$i")"
    done
    echo "(1/3) ...compte les chaises qui t'attendent..." > "$d/chaises/.indice1"

    # Les fausses fenêtres : une seule cache un chiffre
    nb_fenetres="$(alea 3 6)"
    speciale="$(alea 1 "$nb_fenetres")"
    for (( i = 1; i <= nb_fenetres; i++ )); do
        if (( i == speciale )); then
            printf 'Un ciel bleu, peint sur la vitre.\nDans un coin, la peinture s'"'"'écaille. Dessous, un chiffre gravé : %s\n' "$f" > "$d/fenetres/fenetre$i"
        else
            echo "Un ciel bleu, peint sur la vitre. Rien d'autre." > "$d/fenetres/fenetre$i"
        fi
    done

    cat > "$d/guichet/registre.txt" <<'EOF'
REGISTRE DES ENTRÉES
--------------------
~~~~~~~~~~~~  (rayé)
~~~~~~~~~~~~  (rayé)
~~~~~~~~~~~~  (rayé)
~~~~~~~~~~~~  (rayé)
EOF
    echo "(2/3) ...ajoute ce que cachent les fausses fenêtres, puis l'heure qu'il est toujours..." > "$d/guichet/.indice2"
    echo "(3/3) ...et écris juste derrière le numéro qu'on appelle. Présentez-vous à la porte de service." > "$d/poubelle/.indice3"
    echo "Des gobelets vides, des tickets froissés. Tous illisibles." > "$d/poubelle/contenu.txt"

    cat > "$d/guichet/.tablette/ecran.txt" <<'EOF'
Une tablette, posée derrière le guichet. L'écran est fissuré.
Le compartiment de la batterie est vide.
Au dos, quelqu'un a gravé à la pointe d'un couteau :
    « Je l'ai laissée là où l'on m'a appelé. »
Sur la tranche, un bouton d'allumage (./allumer.sh).
Une fois la batterie dans la tablette, il suffira d'appuyer dessus.
EOF
    creer_action "$d/guichet/.tablette/allumer.sh" allumer
    creer_action "$d/porte_service.sh" porte_service
}

# ---------------------------------------------------------------- Niveau 1
generer_niveau1() {
    local base="$1" d="$1/niveau1_ascenseur"
    local m1 m2 x y i
    # y : l'étage de la batterie = le numéro appelé (17 à la première partie)
    y="$(etat_get appel)"
    # Deux boutons arrachés, entre 10 et 99 : le code, ce sont leurs numéros bout à bout
    m1="$(alea 10 99)"
    while [ "$m1" = "$y" ]; do m1="$(alea 10 99)"; done
    m2="$(alea 10 99)"
    while [ "$m2" = "$m1" ] || [ "$m2" = "$y" ]; do m2="$(alea 10 99)"; done
    (( m1 > m2 )) && { i="$m1"; m1="$m2"; m2="$i"; }
    etat_set code1 "$(empreinte "$m1$m2")"

    # x : l'étage habité (la seule porte qui s'ouvre)
    x="$(alea 1 99)"
    while [ "$x" = "$m1" ] || [ "$x" = "$m2" ] || [ "$x" = "$y" ]; do x="$(alea 1 99)"; done

    # Étages etage00 à etage99 (deux chiffres, pour que ls les range dans l'ordre)
    mkdir -p "$d"
    for (( i = 0; i <= 99; i++ )); do
        [ "$i" = "$m1" ] || [ "$i" = "$m2" ] && continue
        mkdir -p "$d/$(printf 'etage%02d' "$i")"
        echo "Ici, rien." > "$d/$(printf 'etage%02d' "$i")/mur.txt"
        echo "Une porte coupe-feu. Verrouillée." > "$d/$(printf 'etage%02d' "$i")/porte.txt"
    done

    # L'étage habité : un mur couvert d'écriture, et la seule porte qui s'ouvre
    local habite; habite="$(printf 'etage%02d' "$x")"
    local graffitis=(
        "je suis déjà passé ici" "ne redescends pas" "IIII IIII IIII IIII" "combien de temps ?"
        "la musique ne s'arrête jamais" "j'ai compté les étages. ils changent." "qui a écrit ça ?"
        "ne réponds pas au message" "ils sont tous pareils" "j'entends l'ascenseur bouger seul"
        "IIII IIII II" "je ne dors plus" "le néon grésille toujours au même rythme"
        "il y a un bouton sans numéro" "on m'a appelé" "pourquoi moi"
    )
    local ligne_code; ligne_code="$(alea 40 160)"
    : > "$d/$habite/mur.txt"
    for (( i = 1; i <= 200; i++ )); do
        if (( i == ligne_code )); then
            echo "Le code n'est pas écrit. Il manque, comme les boutons du panneau." >> "$d/$habite/mur.txt"
        else
            echo "${graffitis[RANDOM % ${#graffitis[@]}]}" >> "$d/$habite/mur.txt"
        fi
    done
    cat > "$d/$habite/porte.txt" <<'EOF'
Une porte coupe-feu. Celle-ci n'est pas tout à fait fermée.
À côté de la poignée, un clavier à code (./porte_coupe_feu.sh).

Sur le chambranle, quelqu'un a écrit, tout petit :
  « Ce mur a trop parlé. Deux cents phrases, et une seule parle du code.
    Inutile de tout lire : grep sait retrouver un mot au milieu du bruit.
    grep mot fichier »
EOF
    creer_action "$d/$habite/porte_coupe_feu.sh" porte_coupe_feu

    # La batterie, cachée (fichier caché) à l'étage du numéro appelé
    echo "Une batterie de tablette. Elle semble encore un peu chargée." > "$d/$(printf 'etage%02d' "$y")/.batterie"

    cat > "$d/regarder_autour.txt" <<EOF
Une cabine d'ascenseur aux parois en miroir. Une musique d'attente tourne en boucle.
À chaque étage, le même palier : moquette grise, néon qui grésille, porte coupe-feu.

Vous voyez :
  - un panneau de 0 à 99, dont deux boutons ont été arrachés    (etage00 … etage99)
  - tout en haut, un bouton sans numéro, éteint                  (bouton_sans_numero.sh)
  - une plaque de cuivre vissée au-dessus des boutons            (plaque.txt)
  - des inscriptions gravées sur le miroir, d'une écriture
    qui te semble familière                                      (graffitis.txt)
${CYAN}→ Pour aller à un étage : cd etage42.  Bloqué ? indices_mode_facile.txt${RESET}
EOF
    cat > "$d/plaque.txt" <<'EOF'
Une plaque de cuivre, vissée au-dessus des boutons :

    « Un seul étage a été habité.
      Ses murs ont trop parlé. »
EOF
    cat > "$d/graffitis.txt" <<'EOF'
Gravé sur le miroir de la cabine, à hauteur d'yeux :

  « un mur qui parle trop, ça pèse lourd.
    ls -l donne le poids de chaque fichier. ls -S les trie, du plus lourd au plus léger.
    les deux ensemble : ls -lS
    et | head -3 pour ne garder que les trois premiers.
    exemple : ls -lS dossier*/fichier.txt | head -3 »
  « grep trouve un mot au milieu de mille »
  « compte les boutons. ls ne ment pas : ce qui manque n'apparaît pas »
  « je suis sorti à mon numéro. j'y ai caché ce qui manque à la tablette.
    ce qui est caché commence par un point, ici comme en bas »
  « pour emporter quelque chose : mv quoi où »
  « le bouton du haut attend un mot. je ne l'ai jamais trouvé »
EOF
    cat > "$d/indices_mode_facile.txt" <<'EOF'
Lis un indice à la fois. Arrête-toi dès que tu as compris.

INDICE 1
L'étage habité est celui dont le mur est le plus lourd.
ls sait trier par taille.



INDICE 2
Le code se cache dans les boutons qui manquent.
Regarde bien la liste des étages.



INDICE 3
Mets les deux boutons manquants bout à bout, du plus petit au plus grand.
EOF
    creer_action "$d/bouton_sans_numero.sh" bouton
}

# L'étage secret, créé par le bouton sans numéro
generer_etage_404() {
    local d; d="$(base_monde)/niveau1_ascenseur/.etage404"
    mkdir -p "$d"
    local sombre=$'\e[2;90m'          # gris très sombre
    local rouge_sombre=$'\e[38;5;88m' # rouge sombre
    cat > "$d/regarder_autour.txt" <<EOF
${GRIS}Rien ne bouge. Rien ne s'ouvre. Rien ne s'exécute.

Pas de moquette. Pas de néon. Peut-être même pas de murs.
Seulement le noir. Épais. Et au centre, une chaise.
Sur la chaise, une caméra.${RESET}   ${ROUGE}${GRAS}● REC${RESET}

${sombre}  Tu entends ta respiration.
      Lente. Régulière.
          ${RESET}${rouge_sombre}...Ce n'est pas la tienne.${RESET}

${ROUGE}Quelqu'un est déjà venu ici. Il a laissé la chaise tournée vers toi.${RESET}
EOF
    creer_action "$d/verite.sh" verite non \
        "# Ce fichier n'attend qu'une chose : qu'on lui donne le droit de s'exécuter."
}

# ---------------------------------------------------------------- Niveau 2
generer_niveau2() {
    local base="$1" d="$1/niveau2_couloir" i chambre
    mkdir -p "$d/porte_metro"
    chambre="chambre$(alea 201 299)"   # la chambre d'où émet le brouillage
    etat_set coffre "$(empreinte 5281)"
    etat_set mdp "$(empreinte miroir)"

    for (( i = 201; i <= 299; i++ )); do
        mkdir -p "$d/chambre$i"
        echo "Ne pas déranger." > "$d/chambre$i/porte.txt"
    done
    # La chambre de l'émetteur
    echo "La porte est entrouverte. Derrière, un grésillement continu." > "$d/$chambre/porte.txt"
    cat > "$d/$chambre/regarder_autour.txt" <<EOF
Une chambre d'hôtel. Le lit n'a jamais été défait.
Sur la table de nuit, un petit boîtier noir clignote : l'émetteur.
C'est lui qui brouille la télévision du couloir.
Au pied du lit, une valise. Étiquette : « Passager n° $(etat_get appel) ».
EOF
    cat > "$d/$chambre/valise.txt" <<'EOF'
Dans la valise, rien d'autre qu'une feuille pliée en quatre.
L'écriture te dit vaguement quelque chose :

  « La télé ne dit la vérité qu'un instant, juste avant la fin.
    Ce qu'elle dit à ce moment-là allume la tablette du guichet.
    Ne pars pas sans l'avoir écoutée jusqu'au bout. »
EOF
    cat > "$d/regarder_autour.txt" <<EOF
Un couloir d'hôtel. Moquette bordeaux, appliques jaunâtres, et le bruit de la
neige télévisée qui remplit tout.

Vous voyez :
  - les chambres 201 à 299, « Ne pas déranger »           (chambre201 … chambre299)
    l'une d'elles a sa porte entrouverte, il en sort un grésillement
  - une vieille télévision qui ne montre que de la neige  (television.sh)
  - un coffre mural                                       (coffre.sh)
  - au bout, une porte MÉTRO avec une serrure             (porte_metro/)
${CYAN}→ Sous la télé semble dépasser une certaine notice… (notice_tv.txt)${RESET}
EOF
    cat > "$d/notice_tv.txt" <<'EOF'
        HÔTEL — NOTICE DU TÉLÉVISEUR D'ÉTAGE

  Image brouillée ?
    Un appareil de l'étage émet sans doute en continu.
    La liste des appareils en fonctionnement s'affiche avec : ps aux
    Elle est longue : filtrez-la avec | grep suivi d'un mot-clé.
    La dernière colonne indique aussi d'où l'appareil émet.
    Chaque appareil porte un numéro (PID, 2e colonne).
    kill suivi de ce numéro met l'appareil hors tension.

  Programmes
    Ne zappez pas avant la fin : certaines informations passent très vite.
    Vous pouvez relancer le téléviseur autant de fois que nécessaire.

  Coffre mural
    Le code est communiqué chaque soir aux clients, à la télévision.

  Clés
    Une clé ne s'utilise que dans sa serrure (mv clé serrure).
EOF
    creer_action "$d/television.sh" television
    creer_action "$d/coffre.sh" coffre
    echo "Une serrure. Il faudrait y mettre une clé." > "$d/porte_metro/serrure.txt"
    creer_action "$d/porte_metro/ouvrir.sh" ouvrir
    demarrer_brouillage "$d/$chambre/emetteur_brouillage"
}

# Lance l'émetteur en arrière-plan : demarrer_brouillage chemin_du_script
demarrer_brouillage() {
    arreter_brouillage
    printf '#!/usr/bin/env bash\n# Émetteur de brouillage\nwhile true; do sleep 1 & wait $!; done\n' > "$1"
    chmod 755 "$1"
    nohup bash "$1" > /dev/null 2>&1 &
    etat_set brouillage_pid "$!"
}

arreter_brouillage() {
    local pid; pid="$(etat_get brouillage_pid)"
    [ -n "$pid" ] && kill "$pid" 2> /dev/null
    return 0
}

# Vrai si le processus de brouillage tourne encore (un processus « zombie » compte comme arrêté)
brouillage_actif() {
    local pid etat_proc
    pid="$(etat_get brouillage_pid)"
    [ -n "$pid" ] || return 1
    etat_proc="$(ps -p "$pid" -o stat= 2> /dev/null)"
    [ -n "$etat_proc" ] && [[ "$etat_proc" != Z* ]]
}

# ---------------------------------------------------------------- Niveau 3
generer_niveau3() {
    local base="$1" d="$1/niveau3_metro" bonne_voie bon_billet l i maintenant tmp
    mkdir -p "$d/voies"
    bonne_voie="$(alea 1 3)"
    etat_set voie "$(empreinte "voie$bonne_voie")"

    cat > "$d/regarder_autour.txt" <<EOF
Un quai de métro désert, carrelage blanc fissuré. Une annonce sonore commence…
puis s'arrête au milieu d'un mot.

Vous voyez :
  - trois rames à l'arrêt, portes ouvertes ; une seule partira  (voies/)
  - un bac d'objets trouvés, scellé comme une archive           (objets_trouves.tar)
  - un composteur en panne
${CYAN}→ Les voyageurs perdus commencent toujours par la borne d'information (borne_info.txt).${RESET}
EOF
    cat > "$d/borne_info.txt" <<'EOF'
        RÉSEAU SOUTERRAIN — BORNE D'INFORMATION

  1. OBJETS TROUVÉS
     Les objets trouvés sont conservés dans une archive scellée.
     Ouverture : tar -xvf suivi du nom de l'archive.

  2. BILLETS
     Tous les billets sont nominatifs : chacun porte le numéro de son
     passager. Votre numéro vous a été attribué dès votre arrivée.
     Un billet qui n'est pas à votre numéro ne vous mènera nulle part.
     Astuce : grep cherche un texte dans plusieurs fichiers à la fois.

  3. COMPOSTAGE
     Composteur hors service. Un billet non composté n'a pas le droit
     d'être exécuté. Compostez-le vous-même : chmod +x suivi du billet.

  4. DÉPARTS
     Panneau en panne. Rappel : seul le dernier train arrivé repart.
     Chaque voie garde la date d'arrivée de sa rame (ls -lt la montre).

  5. EMBARQUEMENT
     Lancez votre billet en indiquant la voie : ./billet voie
     ⚠ Attention : présenter un billet qui n'est pas à votre numéro, ou
       monter dans le mauvais train, est passible d'une amende… de game over !

  ⚠ AVIS AUX VOYAGEURS
     Des voyageurs signalent un étage absent des plans, au-dessus du
     99, accessible depuis l'ascenseur. L'accès répondrait à un mot.
     Une tablette retrouvée derrière un guichet le connaîtrait.
     Le réseau décline toute responsabilité.

  Nous vous remercions de votre patience.
EOF
    # Trois voies, arrivées à des heures différentes : la plus récente est la bonne
    maintenant="$(date +%s)"
    local ages=(7200 5400 3600) ordre=()
    for i in 1 2 3; do [ "$i" != "$bonne_voie" ] && ordre+=("$i"); done
    echo "Une rame, portes ouvertes." > "$d/voies/voie${ordre[0]}"
    echo "Une rame, portes ouvertes." > "$d/voies/voie${ordre[1]}"
    echo "Une rame, portes ouvertes. Le moteur tourne encore." > "$d/voies/voie$bonne_voie"
    touch -d "@$(( maintenant - ages[0] ))" "$d/voies/voie${ordre[0]}"
    touch -d "@$(( maintenant - ages[1] ))" "$d/voies/voie${ordre[1]}"
    touch -d "@$(( maintenant - 60 ))" "$d/voies/voie$bonne_voie"

    # Les objets trouvés : six billets nominatifs, un seul au numéro du joueur
    local appel numeros=() num deja
    appel="$(etat_get appel)"
    tmp="$(mktemp -d)"
    bon_billet="$(echo A B C D E F | tr ' ' '\n' | sed -n "$(alea 1 6)p")"
    etat_set billet "$(empreinte "$bon_billet")"
    for l in A B C D E F; do
        if [ "$l" = "$bon_billet" ]; then
            num="$appel"
        else
            # un autre numéro à deux chiffres, différent de celui du joueur et des autres
            while :; do
                num="$(alea 10 99)"
                deja=0
                for i in "${numeros[@]}" "$appel"; do [ "$i" = "$num" ] && deja=1; done
                [ "$deja" = 0 ] && break
            done
        fi
        numeros+=("$num")
        creer_action "$tmp/billet$l.sh" "billet $l" non "# Billet nominatif — Passager n° $num"
    done
    echo "Un parapluie noir. Sec. Il ne pleut jamais ici." > "$tmp/parapluie.txt"
    tar -cf "$d/objets_trouves.tar" -C "$tmp" .
    rm -rf "$tmp"
}

# Génère tous les niveaux jusqu'à N (mode démo)
generer_jusqua() {
    local base="$1" n="$2" i
    for (( i = 0; i <= n; i++ )); do
        "generer_niveau$i" "$base"
    done
    etat_set niveau "$n"
}
