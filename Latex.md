# LaTeX Compiler – PoC 4

Ce projet est une preuve de concept (PoC) visant à automatiser la **compilation de fichiers LaTeX** dans un environnement Docker, orchestrée par une file de tâches avec **BullMQ** et **Redis**.

---

## Objectif

- Déposer un fichier `.tex` dans un dossier `input/`.
- Le fichier est pris en charge par un **worker Node.js** (BullMQ).
- Le worker déclenche la compilation LaTeX (`pdflatex`) via un container Docker basé sur **TeX Live**.
- Le résultat (PDF, logs, fichiers auxiliaires) est généré dans le dossier `output/`.

En résumé : **`.tex` → `.pdf` automatiquement dans Docker** 

---

## Structure du projet

```bash
latex-compiler/
├── docker-compose.yml          
├── Dockerfile.worker           
├── input/                      
│   └── *.tex
├── output/                     
│   ├── *.pdf
│   ├── *.log
│   └── *.aux
└── worker/
│    ├── package.json            
│    ├── worker.js              
│    └── add-job.js       
└──  startLatexCompilation.sh  
└── compilation.log       

[Fichier .tex] → [Dossier input] → [BullMQ Queue] → [Worker] → [pdflatex] → [PDF]
       ↑               ↑               ↑               ↑           ↑           ↑
   Dépot manuel    Surveillance    Stockage Redis   Traitement   Docker   Sauvegarde
```
# installation automatique
**Donner les droits d'exécution au script**
- chmod +x startLatexCompilation.sh 
- ./startLatexCompilation.sh [fichier.tex-optional]


# installation manuelle

## 1. Cloner le projet
git clone <repository-url>
cd latex-compiler

## 2. Démarrer les services
sudo docker-compose up --build -d

## 3. Vérifier l'état des services
sudo docker-compose ps

## 4. Créer un fichier test
echo '\documentclass{article}\begin{document}Hello World!\end{document}' > input/test.tex

## 5. Lancer la compilation
sudo docker compose exec worker node add-job.js test.tex

## 6. Vérifier le résultat
ls -la output/