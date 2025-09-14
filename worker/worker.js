const { Worker } = require('bullmq');
const { exec } = require('child_process');
const fs = require('fs-extra');
const path = require('path');

const connection = {
    host: process.env.REDIS_HOST || 'localhost',
    port: process.env.REDIS_PORT || 6379
};

const worker = new Worker('latex-compilation', async job => {
    const { filename } = job.data;
    
    console.log(`Traitement du fichier: ${filename}`);
    
    const inputPath = path.join('/app/input', filename);
    const outputPath = path.join('/app/output', filename.replace('.tex', '.pdf'));
    
    // Vérifier que le fichier existe
    if (!await fs.pathExists(inputPath)) {
        throw new Error(`Fichier ${inputPath} non trouvé`);
    }
    
    // Compiler AVEC pdflatex directement (puisqu'on est dans texlive)
    try {
        await new Promise((resolve, reject) => {
            // Commande directe puisque le worker est dans l'image texlive
            exec(`pdflatex -interaction=nonstopmode -output-directory=/app/output ${inputPath}`,
                (error, stdout, stderr) => {
                    if (error) {
                        console.error('Erreur de compilation:', error);
                        console.error('stdout:', stdout);
                        console.error('stderr:', stderr);
                        reject(error);
                    } else {
                        console.log('Compilation réussie');
                        resolve();
                    }
                });
        });
        
        return { success: true, outputFile: outputPath };
        
    } catch (error) {
        console.error('Erreur lors de la compilation:', error);
        throw error;
    }
}, { connection });

console.log('Worker LaTeX démarré et en attente de jobs...');
