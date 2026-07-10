import express, { type Express, type Response } from 'express';
import { create } from '@/api/controllers/create.js';

export function startServer(): Express {
  const api = express();

  api.set('trust proxy', 1);
  api.use(express.json());
  api.use(express.urlencoded({ extended: true }));

  api.post('/api/vps/create', create);

  api.use((res: Response) => {
    res.status(404).json({ success: false, message: 'Not Found' });
  });

  return api;
}
