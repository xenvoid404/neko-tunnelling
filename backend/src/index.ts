import { startServer } from '@/api/index.js';

async function bootstrap(): Promise<void> {
  try {
    const server = startServer().listen(3000, () => {
      console.log('HTTP Server berjalan di port 3000');
    });

    const shutdown = async (signal: string) => {
      console.log(`Signal ${signal} diterima, mematikan sistem...`);
      try {
        server.close(() => {
          console.log('HTTP Server ditutup. Shutdown selesai.');
          process.exit(0);
        });
      } catch (err) {
        console.error(err);
        process.exit(1);
      }
    };

    process.once('SIGINT', () => shutdown('SIGINT'));
    process.once('SIGTERM', () => shutdown('SIGTERM'));
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}

bootstrap();
