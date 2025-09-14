const { Queue } = require('bullmq');

const connection = {
    host: process.env.REDIS_HOST || 'localhost',
    port: process.env.REDIS_PORT || 6379
};

const queue = new Queue('latex-compilation', { connection });

async function addLatexJob(filename) {
    await queue.add('compile-latex', {
        filename: filename,
        timestamp: new Date().toISOString()
    });
    console.log(`✅Job ajoute pour: ${filename}`);
}

// Utiliser l'argument de ligne de commande
const filename = process.argv[2] || 'test.tex';
addLatexJob(filename).then(() => process.exit());
