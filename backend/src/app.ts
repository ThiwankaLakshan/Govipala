import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import path from 'path';
import fs from 'fs';
import userRoutes from './routes/userRoutes';
import locationRoutes from './routes/locationRoutes';
import machineRoutes from './routes/machineRoutes';
import availabilityRoutes from './routes/availabilityRoutes';
import bookingRoutes from './routes/bookingRoutes';
import adminRoutes from './routes/adminRoutes';
import notificationRoutes from './routes/notificationRoutes';
import authRoutes from './routes/authRoutes';

export const app = express();

app.use(
  helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    contentSecurityPolicy: false,
  })
);
app.use(cors({ origin: true, credentials: true }));
app.use(express.json());

const publicDir = path.resolve(__dirname, '../../public');
const indexHtmlPath = path.join(publicDir, 'index.html');
const hasWebBuild = fs.existsSync(indexHtmlPath);

// Health check & API index
const apiInfoPayload = () => ({
  status: 'ok',
  service: 'govipala-api',
  version: 'v1',
  timestamp: new Date().toISOString(),
  endpoints: [
    '/health',
    '/api/v1/health',
    '/api/v1/auth',
    '/api/v1/users',
    '/api/v1/locations',
    '/api/v1/machines',
    '/api/v1/availability',
    '/api/v1/bookings',
    '/api/v1/admin',
    '/api/v1/notifications',
  ],
});

if (!hasWebBuild) {
  app.get('/', (_req, res) => {
    res.status(200).json(apiInfoPayload());
  });
}

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'govipala-api', timestamp: new Date().toISOString() });
});

app.get('/api/v1', (_req, res) => {
  res.status(200).json(apiInfoPayload());
});

app.get('/api/v1/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'govipala-api', timestamp: new Date().toISOString() });
});

// REST API v1 routes
app.use('/api/v1/users', userRoutes);
app.use('/api/v1/locations', locationRoutes);
app.use('/api/v1/machines', machineRoutes);
app.use('/api/v1/availability', availabilityRoutes);
app.use('/api/v1/bookings', bookingRoutes);
app.use('/api/v1/admin', adminRoutes);
app.use('/api/v1/notifications', notificationRoutes);
app.use('/api/v1/auth', authRoutes);

if (hasWebBuild) {
  app.use(
    express.static(publicDir, {
      setHeaders: (res, filePath) => {
        if (filePath.endsWith('index.html') || filePath.endsWith('flutter_bootstrap.js')) {
          res.setHeader('Cache-Control', 'no-cache');
        }
      },
    })
  );

  app.get('/favicon.ico', (_req, res) => {
    res.status(204).end();
  });

  app.get(/^\/(?!api(?:\/|$)|health$).*/, (_req, res) => {
    res.setHeader('Cache-Control', 'no-cache');
    res.sendFile(indexHtmlPath);
  });
}

// Fallback 404 handler
app.use((_req, res) => {
  res.status(404).json({
    error: 'not_found',
    message: 'The requested API endpoint was not found.',
  });
});

// Global error handler
app.use((err: any, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
  console.error('Unhandled API error:', err);
  res.status(500).json({
    error: 'internal_server_error',
    message: 'An unexpected error occurred.',
  });
});

export default app;
