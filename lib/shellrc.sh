# Error Ping 404 — configuration du shell de jeu.
# Chargé par lancer.sh avec : bash --rcfile lib/shellrc.sh -i

source "$(dirname "${BASH_SOURCE[0]}")/etat.sh"
source "$JEU_ROOT/lib/effets.sh"
source "$JEU_ROOT/lib/niveaux.sh"
source "$JEU_ROOT/lib/fins.sh"

alias ls='ls --color=auto'
alias grep='grep --color=auto'

# On garde chaque commande dans l'historique, même répétée : sert à repérer le pwd final
HISTCONTROL=

# Nom du lieu, déduit du dossier courant
__jeu_lieu() {
    case "$PWD" in
        *"/.etage404"*)       echo "Niveau ? · ???" ;;
        *"/niveau0_salle_attente"*)   echo "Niveau 0 · La salle d'attente" ;;
        *"/niveau1_ascenseur"*)       echo "Niveau 1 · L'ascenseur" ;;
        *"/niveau2_couloir"*)         echo "Niveau 2 · Le couloir" ;;
        *"/niveau3_metro"*)           echo "Niveau 3 · Le métro" ;;
        *)                    echo "Hors des murs" ;;
    esac
}

# Chemin courant, affiché depuis la racine du jeu (ex. niveaux/niveau0_salle_attente/fenetres).
# Le dossier boucle_N est volontairement caché : seul pwd montre le vrai chemin.
__jeu_chemin() {
    local chemin
    case "$PWD" in
        "$JEU_ROOT"/*) chemin="${PWD#"$JEU_ROOT"/}" ;;
        *)             chemin="$PWD" ;;
    esac
    echo "$chemin" | sed 's|boucle_[0-9]*/||'
}

# Fin secrète : seul pwd déclenche la révélation finale.
# Tant que le joueur tape autre chose, les indices deviennent de plus en plus clairs.
#   revelation=1 : la vidéo vient de se terminer
#   revelation=2 : on attend le pwd (revel_niveau = nombre d'indices déjà donnés)
#   revelation=3 : révélation jouée
__jeu_revelation() {
    local num cmd niveau
    read -r num cmd <<< "$(HISTTIMEFORMAT= history 1)"
    case "$(etat_get revelation)" in
        1)
            etat_set revelation 2
            etat_set revel_niveau 1
            etat_set revel_num "$num"
            ;;
        2)
            # Pas de nouvelle commande (simple Entrée) : rien à faire
            [ "$num" = "$(etat_get revel_num)" ] && return
            etat_set revel_num "$num"
            if [[ "$cmd" =~ ^[[:space:]]*pwd([[:space:]]|$) ]]; then
                etat_set revelation 3
                fin_revelation
                return
            fi
            niveau=$(( $(etat_get revel_niveau) + 1 ))
            etat_set revel_niveau "$niveau"
            echo
            if (( niveau == 2 )); then
                mystere "...Es-tu bien sûr de savoir où tu te trouves ?"
            else
                mystere "...Demande-toi où tu es (pwd)."
            fi
            ;;
    esac
}

# Exécuté avant chaque affichage du prompt
__jeu_prompt() {
    local aller couleur
    # Après la fin secrète : on est ramené dans la nouvelle salle d'attente
    aller="$(etat_get aller)"
    if [ -n "$aller" ]; then
        etat_set aller ""
        cd "$aller" || true
    fi
    __jeu_revelation
    # Partie terminée : on quitte le shell de jeu
    if [ "$(etat_get fini)" = "1" ]; then
        echo
        exit 0
    fi
    # Temps écoulé
    if (( $(temps_restant) <= 0 )); then
        fin_ratee temps
        echo
        exit 0
    fi
    local reste lieu couleur_lieu="$COUL_PISTE"
    reste="$(temps_restant)"
    if   (( reste > 300 )); then couleur="$VERT"
    elif (( reste > 120 )); then couleur="$JAUNE"
    else couleur="$ROUGE$GRAS"; fi
    lieu="$(__jeu_lieu)"
    [[ "$lieu" == *"?"* ]] && couleur_lieu="$COUL_MYSTERE"
    # Une ligne vide, puis le bandeau du lieu et du temps, puis le dossier courant
    PS1="\n\[$couleur_lieu\]━━ \[$GRAS\]$lieu\[$RESET$couleur_lieu\] ━━ \[$RESET$couleur\]$(temps_formate)\[$RESET$couleur_lieu\] ━━\[$RESET\]\n\[$GRIS\]$(__jeu_chemin)\[$RESET\] \$ "
}
PROMPT_COMMAND=__jeu_prompt

accueil_niveau "$(etat_get niveau)"