#!/bin/bash

# Script d'automatisation pour la compilation LaTeX avec Docker
# Usage: ./startLatexCompilation.sh [fichier.tex-optional]

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variables de configuration
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEX_FILE="${1:-test.tex}"
COMPOSE_FILE="docker-compose.yml"
INPUT_DIR="$PROJECT_DIR/input"
OUTPUT_DIR="$PROJECT_DIR/output"
LOG_FILE="$PROJECT_DIR/compilation.log"

# Fonction de logging
log_message() {
    echo -e "${2}[$(date '+%Y-%m-%d %H:%M:%S')] $1${NC}" | tee -a "$LOG_FILE"
}

# Fonction de gestion d'erreur
error_exit() {
    log_message "❌ ERREUR: $1" "$RED"
    exit 1
}

# Fonction de verification des prerequis
check_requirements() {
    log_message "🔍 Vérification des prérequis..." "$BLUE"
    
    # Vérifier Docker
    if ! command -v docker &> /dev/null; then
        error_exit "Docker n'est pas installé"
    fi
    
    # Vérifier Docker Compose
    if ! command -v docker compose &> /dev/null; then
        error_exit "Docker Compose n'est pas installé"
    fi
    
    # Vérifier que le fichier docker-compose.yml existe
    if [ ! -f "$PROJECT_DIR/$COMPOSE_FILE" ]; then
        error_exit "Le fichier $COMPOSE_FILE n'existe pas"
    fi
    
    log_message "✅ Tous les prérequis sont satisfaits" "$GREEN"
}

# 📂 Fonction de préparation des dossiers
prepare_directories() {
    log_message "📂 Préparation des dossiers..." "$BLUE"
    
    # Créer les dossiers s'ils n'existent pas
    mkdir -p "$INPUT_DIR" "$OUTPUT_DIR"
    
    # Vérifier les permissions
    if [ ! -w "$INPUT_DIR" ] || [ ! -w "$OUTPUT_DIR" ]; then
        error_exit "Permissions insuffisantes sur les dossiers input/output"
    fi
    
    log_message "✅ Dossiers prêts" "$GREEN"
}

##Fonction de preparation du fichier LaTeX
prepare_latex_file() {
    
    local filename=""
    # Si un fichier est spécifié en argument
    if [ "$1" ] && [ -f "$1" ]; then
        local source_file="$1"
        filename=$(basename "$1")
        cp "$source_file" "$INPUT_DIR/$filename"
        echo "$filename"
        return
    fi
    
    # Si aucun fichier spécifié, utiliser le fichier par défaut
    if [ ! -f "$INPUT_DIR/$TEX_FILE" ]; then        
        cat > "$INPUT_DIR/$TEX_FILE" << 'EOF'
\documentclass{article}
\usepackage[utf8]{inputenc}
\usepackage[french]{babel}

\title{Document LaTeX Compilé}
\author{Système de Compilation Automatique}
\date{\today}

\begin{document}

\maketitle

\section{Introduction}
Ce document a été compilé automatiquement via le système Docker LaTeX Compiler.

\section{Contenu}
Voici quelques éléments de test :

\begin{itemize}
    \item Item 1
    \item Item 2
    \item Item 3
\end{itemize}

\section{Formules mathématiques}
Une simple formule : $V = dt$

\section{Conclusion}

\end{document}
EOF
        
        # log_message "Fichier par défaut créé: $TEX_FILE" "$GREEN"
        filename="$TEX_FILE"
    else
        # log_message "Fichier existant: $TEX_FILE" "$GREEN"
        filename="$TEX_FILE"
    fi
    
    echo "$filename"
}

# 🐳 Fonction de construction et démarrage des containers
start_containers() {
    log_message "🐳 Démarrage des containers Docker..." "$BLUE"
    
    # Arrêter les containers existants
    log_message "🛑 Arrêt des containers existants..." "$YELLOW"
    sudo docker compose down -v 2>/dev/null
    
    # Construire et démarrer les containers
    log_message "🔨 Construction des images..." "$YELLOW"
    if ! sudo docker compose up --build -d; then
        error_exit "Échec de la construction des containers"
    fi
    
    # Attendre que les services soient prêts
    log_message "⏳ Attente du démarrage des services..." "$YELLOW"
    sleep 10
    
    # Vérifier que les containers sont en cours d'exécution
    if ! sudo docker compose ps | grep -q "Up"; then
        error_exit "Les containers ne sont pas démarrés correctement"
    fi
    
    log_message "✅ Containers démarrés avec succès" "$GREEN"
}

# 🚀 Fonction d'exécution du job de compilation
run_compilation_job() {
    local filename="$1"
    
    log_message "🚀 Lancement de la compilation de $filename..." "$BLUE"
    
    # Exécuter le job de compilation
    if sudo docker compose exec -T worker node add-job.js "$filename" 2>> "$LOG_FILE"; then
        log_message "✅ Job ajouté à la file d'attente" "$GREEN"
    else
        error_exit "Échec de l'ajout du job"
    fi
     log_message "⏳ tex file path $filename..." "$YELLOW"
    
    # Attendre la compilation
    log_message "⏳ Attente de la compilation..." "$YELLOW"
    
    local max_attempts=100
    local attempt=0
    local pdf_file="${filename%.tex}.pdf"
    
    while [ $attempt -lt $max_attempts ]; do
        if [ -f "$OUTPUT_DIR/$pdf_file" ]; then
            log_message "✅ PDF généré avec succès: $pdf_file" "$GREEN"
            return 0
        fi
        
        attempt=$((attempt + 1))
        sleep 2
        
        # Afficher un indicateur de progression
        if [ $((attempt % 5)) -eq 0 ]; then
            log_message "⏳ Encore en attente... ($attempt/$max_attempts)" "$YELLOW"
        fi
    done
    
    error_exit "Timeout: Le PDF n'a pas été généré après $max_attempts tentatives"
}

# 📊 Fonction d'affichage des résultats
show_results() {
    local filename="$1"
    local pdf_file="${filename%.tex}.pdf"
    
    log_message "📊 RÉSULTATS DE LA COMPILATION" "$BLUE"
    log_message "==========================================" "$BLUE"
    
    # Informations sur le fichier PDF
    if [ -f "$OUTPUT_DIR/$pdf_file" ]; then
        local file_size=$(du -h "$OUTPUT_DIR/$pdf_file" | cut -f1)
        local file_info=$(file "$OUTPUT_DIR/$pdf_file")
        
        log_message "📄 Fichier PDF: $pdf_file" "$GREEN"
        log_message "📏 Taille: $file_size" "$GREEN"
        log_message "🔍 Type: $(echo "$file_info" | cut -d: -f2-)" "$GREEN"
        log_message "📍 Emplacement: $OUTPUT_DIR/$pdf_file" "$GREEN"
        
        # Afficher les fichiers générés
        log_message "📋 Fichiers générés dans output/:" "$BLUE"
        ls -la "$OUTPUT_DIR" | grep -E "\.(pdf|log|aux)$" | while read line; do
            log_message "   $line" "$YELLOW"
        done
    else
        log_message "❌ Aucun PDF généré" "$RED"
    fi
    
    # Afficher les logs de compilation
    if [ -f "$OUTPUT_DIR/${filename%.tex}.log" ]; then
        log_message "📋 Logs de compilation (extrait):" "$BLUE"
        tail -5 "$OUTPUT_DIR/${filename%.tex}.log" | while read line; do
            log_message "   $line" "$YELLOW"
        done
    fi
}

# 🎯 Fonction principale
main() {
    log_message "🚀 DÉMARRAGE DU SYSTÈME DE COMPILATION LATEX" "$BLUE"
    log_message "==========================================" "$BLUE"
    
    # Vérifier les prérequis
    check_requirements
    
    # Préparer les dossiers
    prepare_directories
    
    # Préparer le fichier LaTeX
    local latex_file=$(prepare_latex_file "$1")
    
    # Démarrer les containers
    start_containers
    
    # Exécuter la compilation
    log_message "Préparation du fichier LaTeX..." "$BLUE"
    run_compilation_job "$latex_file"
    
    # Afficher les résultats
    show_results "$latex_file"
    
    log_message "🎉 COMPILATION TERMINÉE AVEC SUCCÈS!" "$GREEN"

    exit 0
}

# 📝 Gestion des signaux
trap 'log_message "🛑 Interruption demandée..." "$RED"; exit 1' INT TERM

# 🚀 Exécution du script
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi