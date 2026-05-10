import { registerAs } from '@nestjs/config';

export default registerAs('system', () => {
  const port = process.env.PORT;

  if (!port) {
    throw new Error('PORT is not defined in .env file');
  }

  return {
    port: parseInt(port, 10),
  };
});
