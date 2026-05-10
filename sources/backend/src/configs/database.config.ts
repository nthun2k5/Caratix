import { registerAs } from '@nestjs/config';

export default registerAs('database', () => {
  const host = process.env.DATABASE_HOST;
  const portStr = process.env.DATABASE_PORT || process.env.DATABASE_POST;
  const user = process.env.DATABASE_USER;
  const password = process.env.DATABASE_PASS;
  const database = process.env.DATABASE_NAME;

  if (!host || !portStr || !user || !password || !database) {
    throw new Error('Missing database configuration in .env');
  }

  return {
    host,
    port: parseInt(portStr, 10),
    user,
    password,
    database,
    schema: process.env.DATABASE_SCHEMA || 'orinox',
  };
});
