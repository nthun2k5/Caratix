import { Client } from 'pg';
import databaseConfig from '../configs/database.config';
import { createLogger } from '../common/logger.common';
import { initializeDatabase } from './init.database';

const logger = createLogger('DatabaseConnect');

export let db: Client;

export async function connectDB() {
  const config = databaseConfig();
  const { host, port, user, password, database } = config;

  try {
    // 1. Khởi tạo DB và đồng bộ schema trước (hàm này tự xử lý việc tạo DB nếu thiếu)
    await initializeDatabase();

    // 2. Sau khi chắc chắn DB đã tồn tại, mới kết nối chính thức
    const client = new Client({ host, port, user, password, database });
    await client.connect();
    
    logger.log(`Connected to database ${database} at ${host}:${port}`);
    db = client;
  } catch (error) {
    logger.error('Failed to connect or initialize database:', error.message);
    throw error;
  }
}
