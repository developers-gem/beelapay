import { env } from './config/env.js';
import { logger } from './config/logger.js';
import { connectMongo } from './config/db.js';
import { createApp } from './app.js';

async function main() {
  await connectMongo();

  const app = createApp();
  const server = app.listen(env.PORT, () => {
    logger.info(`Beelapay API listening on port ${env.PORT} [${env.NODE_ENV}]`);
    logger.info(`OpenAPI docs: http://localhost:${env.PORT}/api/docs`);
  });

  const shutdown = (signal) => {
    logger.info(`Received ${signal}, shutting down gracefully...`);
    server.close(() => {
      logger.info('HTTP server closed.');
      process.exit(0);
    });
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

main().catch((err) => {
  console.error('Fatal error during startup:', err);
  process.exit(1);
});
